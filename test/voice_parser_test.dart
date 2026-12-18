import 'package:flutter_test/flutter_test.dart';
import 'package:milowise/core/utils/category_guesser.dart';
import 'package:milowise/features/voice_logging/services/voice_parser_service.dart';

void main() {
  group('VoiceParserService.parse', () {
    test('amount, item and place', () {
      final p = VoiceParserService.parse(r'Spent $12 on coffee at Blue Bottle');
      expect(p.amount, 12);
      expect(p.merchant, 'Blue Bottle');
      expect(p.category, 'Food');
    });

    test('dollars and cents in words', () {
      final p = VoiceParserService.parse('paid 45.50 dollars for gas');
      expect(p.amount, 45.5);
      expect(p.category, 'Transport');
    });

    test('thousands separator', () {
      final p = VoiceParserService.parse(r'rent was $1,200');
      expect(p.amount, 1200);
      expect(p.category, 'Utilities');
    });

    test('a bare number still counts as the amount', () {
      final p = VoiceParserService.parse('netflix 15.49');
      expect(p.amount, 15.49);
      expect(p.merchant, 'Netflix');
      expect(p.category, 'Entertainment');
    });

    test('no amount and no known words', () {
      final p = VoiceParserService.parse('hmm what was that');
      expect(p.amount, isNull);
      expect(p.category, 'Other');
    });
  });

  group('CategoryGuesser', () {
    test('matches whole words only', () {
      expect(CategoryGuesser.guess('Great Clips barber'), 'Other');
      expect(CategoryGuesser.guess('Las Vegas hotel'), 'Other');
      expect(CategoryGuesser.guess('Business lunch'), 'Food');
    });

    test('longer phrases win', () {
      expect(CategoryGuesser.guess('UBER EATS order'), 'Food');
      expect(CategoryGuesser.guess('Uber ride home'), 'Transport');
    });

    test('ignores apostrophes', () {
      expect(CategoryGuesser.guess("Trader Joe's"), 'Food');
    });
  });
}
