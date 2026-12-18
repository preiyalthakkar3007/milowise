import 'package:flutter_test/flutter_test.dart';
import 'package:milowise/features/bank_import/services/csv_parser_service.dart';

void main() {
  group('CsvParserService.parse', () {
    test('checking account: negatives are spending, deposits skipped', () {
      const csv = 'Details,Posting Date,Description,Amount,Type,Balance\n'
          'DEBIT,12/01/2026,"STARBUCKS STORE 12345 SEATTLE WA",-6.45,DEBIT_CARD,1200.00\n'
          'CREDIT,12/02/2026,"ACME CORP PAYROLL",2500.00,ACH_CREDIT,3700.00\n'
          'DEBIT,12/03/2026,"COMCAST CABLE",-89.99,ACH_DEBIT,3610.01\n';

      final result = CsvParserService.parse(csv);

      expect(result.expenses.length, 2);
      expect(result.skippedCredits, 1);
      expect(result.expenses[0].amount, 6.45);
      expect(result.expenses[0].merchant, 'STARBUCKS STORE');
      expect(result.expenses[0].category, 'Food');
      expect(result.expenses[0].date, DateTime(2026, 12, 1));
      expect(result.expenses[1].category, 'Utilities');
    });

    test('credit card: positive charges are spending, payments skipped', () {
      const csv = 'Transaction Date,Description,Amount\n'
          '2026-11-03,UBER *TRIP,23.10\n'
          '2026-11-04,TARGET 00012345,54.20\n'
          '2026-11-05,NETFLIX.COM,15.49\n'
          '2026-11-20,PAYMENT RECEIVED,-92.79\n';

      final result = CsvParserService.parse(csv);

      expect(result.expenses.map((e) => e.amount), [23.10, 54.20, 15.49]);
      expect(result.skippedCredits, 1);
      expect(result.expenses.map((e) => e.category), ['Transport', 'Shopping', 'Entertainment']);
    });

    test('separate debit and credit columns', () {
      const csv = 'Date,Description,Debit,Credit\n'
          '11/10/2026,WHOLE FOODS MARKET,42.18,\n'
          '11/11/2026,REFUND AMAZON,,19.99\n'
          '11/12/2026,CVS/PHARMACY #1234,8.50,\n';

      final result = CsvParserService.parse(csv);

      expect(result.expenses.length, 2);
      expect(result.skippedCredits, 1);
      expect(result.expenses.first.category, 'Food');
      expect(result.expenses.last.category, 'Health');
    });

    test('skips card payments and transfers even when they are money out', () {
      const csv = 'Date,Description,Amount\n'
          '12/01/2026,CHIPOTLE 2231,-11.25\n'
          '12/02/2026,CHASE CREDIT CRD AUTOPAY,-400.00\n'
          '12/03/2026,Online Transfer to SAV 4455,-100.00\n';

      final result = CsvParserService.parse(csv);

      expect(result.expenses.length, 1);
      expect(result.expenses.single.merchant, 'CHIPOTLE');
      expect(result.skippedCredits, 2);
    });

    test('Windows line endings and account info above the header', () {
      const csv = 'Account Name : Everyday Checking\r\n'
          'Account Number : ****1234\r\n'
          '\r\n'
          'Date,Description,Amount\r\n'
          '12/05/2026,SQ *BLUE BOTTLE COFFEE,-5.75\r\n';

      final result = CsvParserService.parse(csv);

      expect(result.expenses.length, 1);
      expect(result.expenses.single.merchant, 'BLUE BOTTLE COFFEE');
      expect(result.expenses.single.amount, 5.75);
    });

    test('throws a readable error when columns are missing', () {
      expect(
        () => CsvParserService.parse('Date,Foo\n12/01/2026,bar\n'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => CsvParserService.parse('just,some,text\n1,2,3\n'),
        throwsA(isA<FormatException>()),
      );
    });

    test('same row twice gives the same dedupe key', () {
      const csv = 'Date,Description,Amount\n'
          '12/01/2026,Chipotle,-11.25\n'
          '12/01/2026,CHIPOTLE,-11.25\n';
      final e = CsvParserService.parse(csv).expenses;
      expect(e[0].dedupeKey, e[1].dedupeKey);
    });
  });

  group('parseAmount', () {
    test('handles the usual bank formats', () {
      expect(CsvParserService.parseAmount(r'$1,234.56'), 1234.56);
      expect(CsvParserService.parseAmount('-12.00'), -12.0);
      expect(CsvParserService.parseAmount('(12.00)'), -12.0);
      expect(CsvParserService.parseAmount('12.00-'), -12.0);
      expect(CsvParserService.parseAmount(r'-$5'), -5.0);
      expect(CsvParserService.parseAmount(''), isNull);
      expect(CsvParserService.parseAmount('n/a'), isNull);
    });
  });

  group('parseDate', () {
    test('US, ISO and day-first dates', () {
      expect(CsvParserService.parseDate('12/05/2026'), DateTime(2026, 12, 5));
      expect(CsvParserService.parseDate('2026-12-05'), DateTime(2026, 12, 5));
      expect(CsvParserService.parseDate('25/12/2026'), DateTime(2026, 12, 25));
      expect(CsvParserService.parseDate('1/2/26'), DateTime(2026, 1, 2));
    });

    test('rejects impossible dates', () {
      expect(CsvParserService.parseDate('02/31/2026'), isNull);
      expect(CsvParserService.parseDate('13/13/2026'), isNull);
      expect(CsvParserService.parseDate('yesterday'), isNull);
    });
  });
}
