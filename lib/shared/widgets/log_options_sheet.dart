import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../features/bank_import/screens/import_screen.dart';
import '../../features/receipt_scanner/screens/scanner_screen.dart';
import '../../features/transactions/screens/add_expense_screen.dart';
import '../../features/voice_logging/screens/voice_screen.dart';

/// The sheet behind the big center button. Resolves to true if something
/// was saved, so the caller knows to refresh.
Future<bool> showLogOptionsSheet(BuildContext context) async {
  final Widget? page = await showModalBottomSheet<Widget>(
    context: context,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.inactive,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Log an expense',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _LogOption(
              icon: Icons.mic_rounded,
              color: AppColors.primary,
              title: 'Say it',
              subtitle: '"Spent 12 on coffee at Blue Bottle"',
              onTap: () => Navigator.of(ctx).pop(const VoiceScreen()),
            ),
            _LogOption(
              icon: Icons.receipt_long_rounded,
              color: AppColors.cyan,
              title: 'Scan a receipt',
              subtitle: 'Take a photo or pick one from your gallery',
              onTap: () => Navigator.of(ctx).pop(const ScannerScreen()),
            ),
            _LogOption(
              icon: Icons.edit_rounded,
              color: AppColors.accent,
              title: 'Type it in',
              subtitle: 'Amount, place and category',
              onTap: () => Navigator.of(ctx).pop(const AddExpenseScreen()),
            ),
            _LogOption(
              icon: Icons.upload_file_rounded,
              color: AppColors.positive,
              title: 'Import from your bank',
              subtitle: 'Upload a CSV export',
              onTap: () => Navigator.of(ctx).pop(const ImportScreen()),
            ),
          ],
        ),
      ),
    ),
  );

  if (page == null || !context.mounted) return false;
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => page, fullscreenDialog: true),
  );
  return saved == true;
}

class _LogOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LogOption({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      onTap: onTap,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
      ),
    );
  }
}
