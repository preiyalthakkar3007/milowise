import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../shared/widgets/level_up_dialog.dart';
import '../services/csv_parser_service.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  List<ImportedTransaction> _parsedTransactions = [];
  bool _loading = false;
  bool _importing = false;
  bool _imported = false;
  String? _error;
  String? _fileName;
  int _skippedCredits = 0;
  int _alreadyImported = 0;

  Future<void> _pickCsv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() {
      _loading = true;
      _error = null;
      _parsedTransactions = [];
      _skippedCredits = 0;
      _alreadyImported = 0;
      _fileName = result.files.single.name;
    });

    try {
      final parsed = await CsvParserService.parseFile(File(result.files.single.path!));
      final fresh = await _dropAlreadyImported(parsed.expenses);
      if (!mounted) return;
      setState(() {
        _parsedTransactions = fresh;
        _skippedCredits = parsed.skippedCredits;
        _alreadyImported = parsed.expenses.length - fresh.length;
        _loading = false;
        if (fresh.isEmpty) {
          _error = parsed.expenses.isEmpty
              ? "Didn't find any spending in that file."
              : 'Everything in that file is already in Milowise.';
        }
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "${e.message}. Make sure it's the CSV download from your bank, not a PDF statement.";
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = "Couldn't read that file. Try downloading the CSV again.";
        _loading = false;
      });
    }
  }

  /// Importing the same month twice shouldn't double count anything.
  Future<List<ImportedTransaction>> _dropAlreadyImported(
      List<ImportedTransaction> rows) async {
    final user = SupabaseService.currentUser;
    if (user == null || rows.isEmpty) return rows;

    final dates = rows.map((r) => r.date).toList()..sort();
    final existing = await SupabaseService.getTransactions(
      user.id,
      startDate: dates.first,
      endDate: dates.last,
    );
    final seen = existing
        .map((t) => ImportedTransaction(
              amount: t.amount,
              merchant: t.merchant,
              date: t.date,
              category: t.category,
            ).dedupeKey)
        .toSet();
    // Also collapses exact duplicates inside the file itself
    return rows.where((r) => seen.add(r.dedupeKey)).toList();
  }

  Future<void> _importAll() async {
    if (_parsedTransactions.isEmpty) return;
    final user = SupabaseService.currentUser;
    if (user == null) return;

    setState(() => _importing = true);

    try {
      final rows = _parsedTransactions.map((t) => {
        'user_id': user.id,
        'amount': t.amount,
        'category': t.category,
        'merchant': t.merchant,
        'date': t.date.toIso8601String().split('T')[0],
        'log_method': 'import',
      }).toList();

      // Keep each request a reasonable size for big exports
      for (var start = 0; start < rows.length; start += 200) {
        final end = start + 200 < rows.length ? start + 200 : rows.length;
        await SupabaseService.bulkInsertTransactions(rows.sublist(start, end));
      }

      final xp = await SupabaseService.tryAwardXp(
        XpReason.import,
        count: _parsedTransactions.length,
      );
      await ref.read(profileProvider.notifier).refresh(user.id);
      if (!mounted) return;

      setState(() {
        _importing = false;
        _imported = true;
      });

      if (xp != null && xp.leveledUp) {
        await showLevelUpDialog(context, xp.level);
      }
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = "Import didn't go through. Check your connection and try again.";
        _importing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(
          'Import Transactions',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pick a file
            if (_parsedTransactions.isEmpty && !_loading) ...[
              _ImportCard(
                title: 'Choose a CSV file',
                subtitle: 'Exported from your bank or card',
                icon: Icons.table_chart,
                color: AppColors.positive,
                onTap: _pickCsv,
              ),
              const SizedBox(height: 20),
              Text(
                'Where do I get one?',
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "On your bank's website, open the account's activity, pick a date "
                'range and look for Download or Export. Choose CSV (sometimes '
                'called "spreadsheet" or "Excel"). Only spending gets imported; '
                'pay, refunds and card payments are skipped.',
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Loading
            if (_loading)
              Column(
                children: [
                  const SizedBox(height: 40),
                  const MiloWidget(size: 100, mood: MiloMood.excited),
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Parsing your file...',
                    style: GoogleFonts.inter(color: AppColors.textSecondary),
                  ),
                ],
              ),

            // Error
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.expenseRed.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!, style: const TextStyle(color: AppColors.expenseRed, fontSize: 13)),
              ),

            // Preview table
            if (_parsedTransactions.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_parsedTransactions.length} transactions found',
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_fileName != null)
                    Flexible(
                      child: Text(
                        _fileName!,
                        style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              if (_skippedCredits > 0 || _alreadyImported > 0) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (_skippedCredits > 0)
                      'Skipped $_skippedCredits deposits, refunds or transfers',
                    if (_alreadyImported > 0)
                      '$_alreadyImported already in Milowise',
                  ].join(' · '),
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
              const SizedBox(height: 12),

              // Table header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: ['Date', 'Merchant', 'Amount', 'Category']
                      .map((h) => Expanded(
                    child: Text(h, style: GoogleFonts.inter(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    )),
                  ))
                      .toList(),
                ),
              ),

              // Rows (max 20 preview)
              ...(_parsedTransactions.take(20).map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.navBorder.withAlpha(80))),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(
                      '${t.date.month}/${t.date.day}',
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 11),
                    )),
                    Expanded(child: Text(
                      t.merchant,
                      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )),
                    Expanded(child: Text(
                      '\$${t.amount.toStringAsFixed(2)}',
                      style: GoogleFonts.inter(color: AppColors.expenseRed, fontSize: 11),
                    )),
                    Expanded(child: Text(
                      t.category,
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 11),
                    )),
                  ],
                ),
              ))),

              if (_parsedTransactions.length > 20)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '... and ${_parsedTransactions.length - 20} more',
                    style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 24),

              if (_imported) ...[
                const MiloWidget(size: 100, mood: MiloMood.excited),
                const SizedBox(height: 8),
                Center(
                  child: MiloSpeechBubble(
                    message: '${_parsedTransactions.length} transactions imported! 🎉',
                  ),
                ),
              ] else
                _importing
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : GradientButton(
                  label: 'Import ${_parsedTransactions.length} Transactions',
                  onPressed: _importAll,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ImportCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
