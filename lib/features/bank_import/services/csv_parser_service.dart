import 'dart:io';
import 'package:csv/csv.dart';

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
}

class CsvParserService {
  static Future<List<ImportedTransaction>> parse(File file) async {
    final contents = await file.readAsString();
    final rows = const CsvToListConverter().convert(contents, eol: '\n');

    if (rows.isEmpty) return [];

    final transactions = <ImportedTransaction>[];

    // Try to auto-detect column positions from header
    final header = rows.first.map((e) => e.toString().toLowerCase()).toList();

    int dateCol = -1;
    int amountCol = -1;
    int descCol = -1;

    for (var i = 0; i < header.length; i++) {
      final h = header[i];
      if (h.contains('date') && dateCol == -1) dateCol = i;
      if ((h.contains('amount') || h.contains('debit') || h.contains('charge')) && amountCol == -1) amountCol = i;
      if ((h.contains('desc') || h.contains('merchant') || h.contains('name') || h.contains('memo')) && descCol == -1) descCol = i;
    }

    // Fallback to common column indices
    if (dateCol == -1) dateCol = 0;
    if (amountCol == -1) amountCol = 3;
    if (descCol == -1) descCol = 2;

    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 2) continue;

      try {
        final dateStr = row[dateCol].toString().trim();
        final amountStr = row[amountCol].toString()
            .replaceAll(RegExp(r'[^\d.\-]'), '');
        final desc = descCol < row.length ? row[descCol].toString().trim() : 'Unknown';

        final date = _parseDate(dateStr);
        final amount = double.tryParse(amountStr)?.abs();

        if (date == null || amount == null || amount <= 0) continue;

        transactions.add(ImportedTransaction(
          amount: amount,
          merchant: desc.isEmpty ? 'Unknown' : desc,
          date: date,
          category: guessCategory(desc),
        ));
      } catch (_) {
        continue;
      }
    }

    return transactions;
  }

  static DateTime? _parseDate(String s) {
    if (s.isEmpty) return null;
    final formats = [
      RegExp(r'^(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})$'),
      RegExp(r'^(\d{4})[/\-](\d{1,2})[/\-](\d{1,2})$'),
    ];

    for (final fmt in formats) {
      final m = fmt.firstMatch(s);
      if (m != null) {
        try {
          if (fmt.pattern.startsWith(r'^(\d{4})')) {
            return DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
          } else {
            final y = int.parse(m.group(3)!);
            return DateTime(y < 100 ? 2000 + y : y, int.parse(m.group(1)!), int.parse(m.group(2)!));
          }
        } catch (_) {}
      }
    }

    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  static String guessCategory(String desc) {
    final lower = desc.toLowerCase();
    if (RegExp(r'starbucks|coffee|mcd|burger|pizza|food|restaurant|cafe|grocery').hasMatch(lower)) return 'Food';
    if (RegExp(r'uber|lyft|gas|parking|transit|airline|flight').hasMatch(lower)) return 'Transport';
    if (RegExp(r'amazon|walmart|target|shopping|store').hasMatch(lower)) return 'Shopping';
    if (RegExp(r'netflix|spotify|hulu|movie|gaming|entertainment').hasMatch(lower)) return 'Entertainment';
    if (RegExp(r'pharmacy|cvs|walgreen|doctor|gym|hospital').hasMatch(lower)) return 'Health';
    if (RegExp(r'electric|water|internet|phone|rent|utility').hasMatch(lower)) return 'Utilities';
    return 'Other';
  }
}
