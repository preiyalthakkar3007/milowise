import '../../../core/utils/category_guesser.dart';

class ParsedTransaction {
  final double? amount;
  final String? merchant;
  final String? category;
  final String rawText;

  const ParsedTransaction({
    this.amount,
    this.merchant,
    this.category,
    required this.rawText,
  });
}

class VoiceParserService {
  static ParsedTransaction parse(String text) {
    final lower = text.toLowerCase().trim();

    // Extract amount
    double? amount;
    final amountPatterns = [
      RegExp(r'\$(\d+(?:\.\d{1,2})?)'),
      RegExp(r'(\d+(?:\.\d{1,2})?)\s*dollars?'),
      RegExp(r'spent\s+(\d+(?:\.\d{1,2})?)'),
      RegExp(r'paid\s+(\d+(?:\.\d{1,2})?)'),
      RegExp(r'(\d+(?:\.\d{1,2})?)\s*bucks?'),
    ];

    for (final pattern in amountPatterns) {
      final match = pattern.firstMatch(lower);
      if (match != null) {
        amount = double.tryParse(match.group(1)!);
        if (amount != null) break;
      }
    }

    // Extract merchant
    String? merchant;
    final merchantPatterns = [
      RegExp(r'\bat\s+([a-z\s]+?)(?:\s+for|\s+on|\s+\$|\s+\d|$)'),
      RegExp(r'\bfrom\s+([a-z\s]+?)(?:\s+for|\s+on|\s+\$|\s+\d|$)'),
      RegExp(r'\bon\s+([a-z\s]+?)(?:\s+for|\s+at|\s+\$|\s+\d|$)'),
    ];

    for (final pattern in merchantPatterns) {
      final match = pattern.firstMatch(lower);
      if (match != null) {
        final raw = match.group(1)!.trim();
        if (raw.isNotEmpty && raw.split(' ').length <= 4) {
          merchant = _capitalize(raw);
          break;
        }
      }
    }

    // Category from keywords; a known store name doubles as the merchant
    String? category;
    final match = CategoryGuesser.match(lower);
    if (match != null) {
      category = match.$2;
      merchant ??= _capitalize(match.$1);
    }

    return ParsedTransaction(
      amount: amount,
      merchant: merchant,
      category: category ?? 'Other',
      rawText: text,
    );
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }
}
