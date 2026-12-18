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
import '../services/pdf_parser_service.dart';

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

  Future<void> _pickCsv() async {
    setState(() {
      _loading = true;
      _error = null;
      _parsedTransactions = [];
    });

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null || result.files.single.path == null) {
      setState(() => _loading = false);
      return;
    }

    final file = File(result.files.single.path!);
    _fileName = result.files.single.name;

    try {
      final transactions = await CsvParserService.parse(file);
      setState(() {
        _parsedTransactions = transactions;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Could not parse CSV: $e';
        _loading = false;
      });
    }
  }

  Future<void> _pickPdf() async {
    setState(() {
      _loading = true;
      _error = null;
      _parsedTransactions = [];
    });

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null || result.files.single.path == null) {
      setState(() => _loading = false);
      return;
    }

    final file = File(result.files.single.path!);
    _fileName = result.files.single.name;

    try {
      final transactions = await PdfParserService.parse(file);
      setState(() {
        _parsedTransactions = transactions;
        _loading = false;
        if (transactions.isEmpty) {
          _error = 'No transactions found in PDF. Try importing as CSV instead.';
        }
      });
    } catch (e) {
      setState(() {
        _error = 'Could not parse PDF: $e';
        _loading = false;
      });
    }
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

      await SupabaseService.bulkInsertTransactions(rows);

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
    } catch (e) {
      setState(() {
        _error = 'Import failed: $e';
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
            // Import type cards
            if (_parsedTransactions.isEmpty && !_loading) ...[
              Row(
                children: [
                  Expanded(
                    child: _ImportCard(
                      title: 'Import PDF',
                      subtitle: 'Bank statements',
                      icon: Icons.picture_as_pdf,
                      color: AppColors.expenseRed,
                      onTap: _pickPdf,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ImportCard(
                      title: 'Import CSV',
                      subtitle: 'Transaction exports',
                      icon: Icons.table_chart,
                      color: AppColors.positive,
                      onTap: _pickCsv,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Connect bank pill
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.inactive.withAlpha(60)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.account_balance, color: AppColors.inactive, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      'Connect Bank',
                      style: GoogleFonts.poppins(
                        color: AppColors.inactive,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Plaid integration coming soon',
                      style: GoogleFonts.inter(
                        color: AppColors.inactive,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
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
                    Text(
                      _fileName!,
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                    ),
                ],
              ),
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
