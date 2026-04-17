import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResult {
  final double? amount;
  final String? merchant;
  final DateTime? date;
  final String rawText;

  const OcrResult({
    this.amount,
    this.merchant,
    this.date,
    required this.rawText,
  });
}

class OcrService {
  static final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  static Future<OcrResult> processImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    final text = recognizedText.text;
    return _parseReceiptText(text);
  }

  static OcrResult _parseReceiptText(String text) {
    final lower = text.toLowerCase();

    // Extract total amount (look for TOTAL, AMOUNT, etc.)
    double? amount;
    final totalPatterns = [
      RegExp(r'total[:\s]+\$?(\d+\.\d{2})', caseSensitive: false),
      RegExp(r'amount due[:\s]+\$?(\d+\.\d{2})', caseSensitive: false),
      RegExp(r'grand total[:\s]+\$?(\d+\.\d{2})', caseSensitive: false),
      RegExp(r'subtotal[:\s]+\$?(\d+\.\d{2})', caseSensitive: false),
      RegExp(r'\$(\d+\.\d{2})'),
    ];

    for (final pattern in totalPatterns) {
      final matches = pattern.allMatches(lower).toList();
      if (matches.isNotEmpty) {
        // Take the last match for totals
        final match = matches.last;
        amount = double.tryParse(match.group(1)!);
        if (amount != null) break;
      }
    }

    // Extract merchant (first meaningful line)
    String? merchant;
    final lines = text.split('\n').where((l) => l.trim().length > 2).toList();
    if (lines.isNotEmpty) {
      merchant = lines.first.trim();
      if (merchant.length > 40) merchant = merchant.substring(0, 40);
    }

    // Extract date
    DateTime? date;
    final datePatterns = [
      RegExp(r'(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})'),
      RegExp(r'(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)\w*\s+(\d{1,2})[,\s]+(\d{4})',
          caseSensitive: false),
    ];
    for (final pattern in datePatterns) {
      final match = pattern.firstMatch(lower);
      if (match != null) {
        try {
          if (pattern.pattern.contains('jan')) {
            // Word month format
            final months = {
              'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
              'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12
            };
            final month = months[match.group(1)!.substring(0, 3).toLowerCase()] ?? 1;
            date = DateTime(
              int.parse(match.group(3)!),
              month,
              int.parse(match.group(2)!),
            );
          } else {
            final parts = match.group(0)!.split(RegExp(r'[/\-]'));
            date = DateTime(
              int.parse(parts[2].length == 2 ? '20${parts[2]}' : parts[2]),
              int.parse(parts[0]),
              int.parse(parts[1]),
            );
          }
          break;
        } catch (_) {}
      }
    }

    return OcrResult(
      amount: amount,
      merchant: merchant,
      date: date,
      rawText: text,
    );
  }

  static void dispose() {
    _textRecognizer.close();
  }
}
