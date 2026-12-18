/// Guesses a spending category from free text: a voice note, a store name
/// off a receipt, or a bank statement description.
///
/// Matches whole words only, so "barber" doesn't count as a bar and
/// "Las Vegas" doesn't count as gas.
class CategoryGuesser {
  // Longer phrases first so "uber eats" wins over "uber".
  static const List<(String, String)> _keywords = [
    // Food
    ('uber eats', 'Food'),
    ('whole foods', 'Food'),
    ('trader joe', 'Food'),
    ('trader joes', 'Food'),
    ('taco bell', 'Food'),
    ('panera', 'Food'),
    ('safeway', 'Food'),
    ('kroger', 'Food'),
    ('aldi', 'Food'),
    ('coffee', 'Food'),
    ('starbucks', 'Food'),
    ('dunkin', 'Food'),
    ('mcdonalds', 'Food'),
    ('mcdonald', 'Food'),
    ('burger', 'Food'),
    ('pizza', 'Food'),
    ('chipotle', 'Food'),
    ('subway', 'Food'),
    ('lunch', 'Food'),
    ('dinner', 'Food'),
    ('breakfast', 'Food'),
    ('brunch', 'Food'),
    ('snacks', 'Food'),
    ('food', 'Food'),
    ('restaurant', 'Food'),
    ('cafe', 'Food'),
    ('bakery', 'Food'),
    ('grocery', 'Food'),
    ('groceries', 'Food'),
    ('doordash', 'Food'),
    ('ubereats', 'Food'),
    ('grubhub', 'Food'),
    ('instacart', 'Food'),
    // Transport
    ('uber', 'Transport'),
    ('lyft', 'Transport'),
    ('taxi', 'Transport'),
    ('bus', 'Transport'),
    ('metro', 'Transport'),
    ('transit', 'Transport'),
    ('gas', 'Transport'),
    ('fuel', 'Transport'),
    ('shell', 'Transport'),
    ('chevron', 'Transport'),
    ('parking', 'Transport'),
    ('train', 'Transport'),
    ('flight', 'Transport'),
    ('airline', 'Transport'),
    ('airlines', 'Transport'),
    ('transport', 'Transport'),
    // Shopping
    ('best buy', 'Shopping'),
    ('amazon', 'Shopping'),
    ('amzn', 'Shopping'),
    ('walmart', 'Shopping'),
    ('target', 'Shopping'),
    ('costco', 'Shopping'),
    ('ikea', 'Shopping'),
    ('shopping', 'Shopping'),
    ('clothes', 'Shopping'),
    ('shoes', 'Shopping'),
    // Entertainment
    ('netflix', 'Entertainment'),
    ('spotify', 'Entertainment'),
    ('hulu', 'Entertainment'),
    ('disney plus', 'Entertainment'),
    ('steam', 'Entertainment'),
    ('movie', 'Entertainment'),
    ('movies', 'Entertainment'),
    ('cinema', 'Entertainment'),
    ('gaming', 'Entertainment'),
    ('game', 'Entertainment'),
    ('concert', 'Entertainment'),
    ('tickets', 'Entertainment'),
    ('bar', 'Entertainment'),
    ('drinks', 'Entertainment'),
    // Health
    ('pharmacy', 'Health'),
    ('cvs', 'Health'),
    ('walgreens', 'Health'),
    ('doctor', 'Health'),
    ('gym', 'Health'),
    ('hospital', 'Health'),
    ('medicine', 'Health'),
    ('dental', 'Health'),
    ('dentist', 'Health'),
    // Utilities
    ('electric', 'Utilities'),
    ('electricity', 'Utilities'),
    ('water bill', 'Utilities'),
    ('internet', 'Utilities'),
    ('comcast', 'Utilities'),
    ('verizon', 'Utilities'),
    ('phone bill', 'Utilities'),
    ('utilities', 'Utilities'),
    ('utility', 'Utilities'),
    ('rent', 'Utilities'),
    ('insurance', 'Utilities'),
  ];

  static final List<(RegExp, String, String)> _patterns = [
    for (final (word, category) in _keywords)
      (RegExp('\\b${RegExp.escape(word)}\\b'), word, category),
  ];

  /// The first keyword found in [text] and its category, or null.
  static (String keyword, String category)? match(String text) {
    final lower = text.toLowerCase().replaceAll("'", '');
    for (final (pattern, word, category) in _patterns) {
      if (pattern.hasMatch(lower)) return (word, category);
    }
    return null;
  }

  /// The guessed category, falling back to 'Other'.
  static String guess(String text) => match(text)?.$2 ?? 'Other';
}
