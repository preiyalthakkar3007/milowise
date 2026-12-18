import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../services/supabase_service.dart';

/// Asks for a monthly budget and saves it. Returns true if it was saved.
Future<bool> showBudgetDialog(
  BuildContext context,
  WidgetRef ref, {
  double? current,
}) async {
  final controller = TextEditingController(
    text: current != null ? current.toStringAsFixed(0) : '',
  );
  final messenger = ScaffoldMessenger.of(context);

  final amount = await showDialog<double>(
    context: context,
    builder: (ctx) {
      String? error;
      return StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text(
            'Monthly budget',
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How much do you want to spend in a month? Milo will keep an eye on it.',
                style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 20),
                decoration: InputDecoration(prefixText: '\$ ', errorText: error),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final value = double.tryParse(controller.text);
                if (value == null || value <= 0) {
                  setDialogState(() => error = 'Enter an amount above zero');
                  return;
                }
                Navigator.of(ctx).pop(value);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    },
  );
  final user = SupabaseService.currentUser;
  if (amount == null || user == null) return false;

  try {
    await ref.read(profileProvider.notifier).updateMonthlyBudget(user.id, amount);
    return true;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text("Couldn't save your budget. Try again.")),
    );
    return false;
  }
}
