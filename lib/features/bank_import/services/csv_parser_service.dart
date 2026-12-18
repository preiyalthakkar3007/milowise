import 'dart:io';
import 'package:csv/csv.dart';
import '../../../core/utils/category_guesser.dart';

class ImportedTransaction {
  final double amount;
  final String merchant;
  final DateTime date;
  final String category;

  const ImportedTransaction({
    required this.amount,
    required this.merchant,
    required this.date,
    required this.category,
  });

  /// Used to spot rows that were already imported.
  String get dedupeKey =>
      '${date.year}-${date.month}-${date.day}|${amount.toStringAsFixed(2)}|${merchant.toLowerCase()}';
}

class CsvParseResult {
  final List<ImportedTransaction> expenses;

  /// Rows skipped as money coming in (pay, refunds) or transfers between
  /// your own accounts (card payments, savings).
  final int skippedCredits;

  const CsvParseResult(this.expenses, this.skippedCredits);
}

/// Reads bank and card CSV exports.
///
/// Banks don't agree on a format, so this looks for the header row, then
/// works out whether spending is a negative amount, a positive amount, or
/// sits in its own Debit column, and only keeps the money going out.
class CsvParserService {
  static final _transferPattern = RegExp(
    r'payment thank you|autopay|auto pay|online transfer|transfer (to|from)|'
    r'credit card payment|card payment|epay|zelle to savings',
    caseSensitive: false,
  );

  static Future<CsvParseResult> parseFile(File file) async {
    return parse(await file.readAsString());
  }

  static CsvParseResult parse(String contents) {
    final normalized = contents.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
        .convert(normalized)
        .where((r) => r.any((c) => c.toString().trim().isNotEmpty))
        .toList();
    if (rows.isEmpty) return const CsvParseResult([], 0);

    // Some exports put account details above the real header
    final headerIndex = rows.indexWhere((r) => r
        .map((c) => c.toString().toLowerCase())
        .any((c) => c.contains('date')));
    if (headerIndex == -1) {
      throw const FormatException("Couldn't find a header row with a date column");
    }
    final header = rows[headerIndex].map((c) => c.toString().trim().toLowerCase()).toList();
    final body = rows.sublist(headerIndex + 1);

    int find(bool Function(String h) test) => header.indexWhere(test);

    final dateCol = find((h) => h.contains('date') && !h.contains('post'));
    final fallbackDateCol = find((h) => h.contains('date'));
    // Several banks have both "Details" and "Description"; prefer the most
    // descriptive one that exists.
    int firstOf(List<bool Function(String h)> tests) {
      for (final t in tests) {
        final i = find(t);
        if (i != -1) return i;
      }
      return -1;
    }

    final descCol = firstOf([
      (h) => h.contains('desc'),
      (h) => h.contains('merchant') || h.contains('payee'),
      (h) => h == 'name' || h.contains('memo'),
      (h) => h.contains('details'),
    ]);
    final debitCol = find((h) => h == 'debit' || h.contains('withdrawal') || h.contains('debit amount'));
    final creditCol = find((h) => h == 'credit' || h.contains('deposit') || h.contains('credit amount'));
    final amountCol = find((h) => h.contains('amount') && !h.contains('balance'));
    final typeCol = find((h) => h == 'type' || h == 'transaction type');

    final useDate = dateCol != -1 ? dateCol : fallbackDateCol;
    if (descCol == -1 || (amountCol == -1 && debitCol == -1)) {
      throw const FormatException(
          "Couldn't tell which columns hold the description and amount");
    }

    String cell(List<dynamic> row, int col) =>
        col >= 0 && col < row.length ? row[col].toString().trim() : '';

    // With a single amount column, figure out which sign means spending.
    // Checking accounts show purchases as negative; many card exports show
    // charges as positive and payments as negative. Purchases are almost
    // always the majority, so go with whichever sign is more common.
    var spendingIsNegative = true;
    if (debitCol == -1) {
      var negatives = 0, positives = 0;
      for (final row in body) {
        final v = parseAmount(cell(row, amountCol));
        if (v == null || v == 0) continue;
        v < 0 ? negatives++ : positives++;
      }
      spendingIsNegative = negatives >= positives;
    }

    final expenses = <ImportedTransaction>[];
    var skippedCredits = 0;

    for (final row in body) {
      final date = parseDate(cell(row, useDate));
      if (date == null) continue;

      double? spent;
      if (debitCol != -1) {
        final debit = parseAmount(cell(row, debitCol));
        if (debit != null && debit != 0) {
          spent = debit.abs();
        } else if (parseAmount(cell(row, creditCol)) != null) {
          skippedCredits++;
          continue;
        } else if (amountCol != -1) {
          final v = parseAmount(cell(row, amountCol));
          if (v != null && v < 0) spent = v.abs();
        }
      } else {
        final v = parseAmount(cell(row, amountCol));
        if (v == null || v == 0) continue;
        // A Type column can only rule a row out; the sign decides the rest
        final type = cell(row, typeCol).toLowerCase();
        final clearlyIncoming = type.contains('credit') ||
            type.contains('deposit') ||
            type.contains('refund') ||
            type.contains('return');
        if (clearlyIncoming || (v < 0) != spendingIsNegative) {
          skippedCredits++;
          continue;
        }
        spent = v.abs();
      }

      if (spent == null || spent <= 0) continue;

      // Paying off a card or moving money between your own accounts isn't spending
      final rawDesc = cell(row, descCol);
      if (_transferPattern.hasMatch(rawDesc)) {
        skippedCredits++;
        continue;
      }

      final desc = cleanDescription(rawDesc);
      expenses.add(ImportedTransaction(
        amount: double.parse(spent.toStringAsFixed(2)),
        merchant: desc.isEmpty ? 'Unknown' : desc,
        date: date,
        category: CategoryGuesser.guess(desc),
      ));
    }

    return CsvParseResult(expenses, skippedCredits);
  }

  /// Handles "$1,234.56", "-12.00", "(12.00)" and "12.00-".
  static double? parseAmount(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    var negative = false;
    if (s.startsWith('(') && s.endsWith(')')) {
      negative = true;
      s = s.substring(1, s.length - 1);
    }
    if (s.endsWith('-')) {
      negative = true;
      s = s.substring(0, s.length - 1);
    }
    s = s.replaceAll(RegExp(r'[^\d.\-]'), '');
    if (s.startsWith('-')) {
      negative = !negative;
      s = s.substring(1);
    }
    final v = double.tryParse(s);
    if (v == null) return null;
    return negative ? -v : v;
  }

  /// US style M/D/Y by default, but switches to D/M/Y when the first number
  /// can't be a month. Also takes ISO dates.
  static DateTime? parseDate(String s) {
    s = s.trim();
    if (s.isEmpty) return null;

    final iso = RegExp(r'^(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})').firstMatch(s);
    if (iso != null) {
      return _safeDate(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
    }

    final us = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})').firstMatch(s);
    if (us != null) {
      var a = int.parse(us[1]!), b = int.parse(us[2]!);
      var y = int.parse(us[3]!);
      if (y < 100) y += 2000;
      if (a > 12 && b <= 12) {
        final t = a;
        a = b;
        b = t;
      }
      return _safeDate(y, a, b);
    }
    return null;
  }

  static DateTime? _safeDate(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    // DateTime rolls 2/31 over into March; treat that as invalid
    return date.month == m ? date : null;
  }

  /// Bank descriptions are noisy: "SQ *BLUE BOTTLE COFFEE 1234 SAN FRANCISCO CA".
  /// Trim the payment-processor prefixes and trailing reference numbers.
  static String cleanDescription(String raw) {
    var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceFirst(RegExp(r'^(SQ|TST|SP|PP|PAYPAL|POS|DEBIT CARD PURCHASE)\s*\*?\s*', caseSensitive: false), '');
    s = s.replaceFirst(RegExp(r'\s+#?\d{3,}.*$'), '');
    if (s.length > 40) s = s.substring(0, 40).trim();
    return s;
  }
}
