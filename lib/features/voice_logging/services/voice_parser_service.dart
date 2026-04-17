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
  static const Map<String, String> _categoryKeywords = {
    // Food
    'coffee': 'Food',
    'starbucks': 'Food',
    'mcdonalds': 'Food',
    'mcdonald': 'Food',
    'burger': 'Food',
    'pizza': 'Food',
    'chipotle': 'Food',
    'subway': 'Food',
    'lunch': 'Food',
    'dinner': 'Food',
    'breakfast': 'Food',
    'food': 'Food',
    'restaurant': 'Food',
    'cafe': 'Food',
    'grocery': 'Food',
    'groceries': 'Food',
    'whole foods': 'Food',
    'trader joe': 'Food',
    'doordash': 'Food',
    'ubereats': 'Food',
    'grubhub': 'Food',
    'instacart': 'Food',
    // Transport
    'uber': 'Transport',
    'lyft': 'Transport',
    'taxi': 'Transport',
    'bus': 'Transport',
    'metro': 'Transport',
    'gas': 'Transport',
    'parking': 'Transport',
    'train': 'Transport',
    'flight': 'Transport',
    'airline': 'Transport',
    'transport': 'Transport',
    // Shopping
    'amazon': 'Shopping',
    'walmart': 'Shopping',
    'target': 'Shopping',
    'costco': 'Shopping',
    'shopping': 'Shopping',
    'clothes': 'Shopping',
    'shoes': 'Shopping',
    'best buy': 'Shopping',
    // Entertainment
    'netflix': 'Entertainment',
    'spotify': 'Entertainment',
    'hulu': 'Entertainment',
    'movie': 'Entertainment',
    'cinema': 'Entertainment',
    'gaming': 'Entertainment',
    'game': 'Entertainment',
    'concert': 'Entertainment',
    'bar': 'Entertainment',
    'drink': 'Entertainment',
    // Health
    'pharmacy': 'Health',
    'cvs': 'Health',
    'walgreens': 'Health',
    'doctor': 'Health',
    'gym': 'Health',
    'hospital': 'Health',
    'medicine': 'Health',
    'dental': 'Health',
    // Utilities
    'electric': 'Utilities',
    'electricity': 'Utilities',
    'water': 'Utilities',
    'internet': 'Utilities',
    'phone': 'Utilities',
    'utilities': 'Utilities',
    'rent': 'Utilities',
    'insurance': 'Utilities',
  };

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

    // Extract category from merchant or keywords
    String? category;
    for (final entry in _categoryKeywords.entries) {
      if (lower.contains(entry.key)) {
        category = entry.value;
        // Also set merchant from keyword if not found
        merchant ??= _capitalize(entry.key);
        break;
      }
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
