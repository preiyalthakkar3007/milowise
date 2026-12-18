import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/widgets/level_up_dialog.dart';
import '../../auth/providers/auth_provider.dart';

/// Values to start the form with, e.g. from a scanned receipt or a voice
/// note that needs a correction before saving.
class ExpenseDraft {
  final double? amount;
  final String? merchant;
  final String? category;
  final DateTime? date;
  final String logMethod;

  const ExpenseDraft({
    this.amount,
    this.merchant,
    this.category,
    this.date,
    this.logMethod = 'manual',
  });
}

class AddExpenseScreen extends ConsumerStatefulWidget {
  final ExpenseDraft draft;

  const AddExpenseScreen({super.key, this.draft = const ExpenseDraft()});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _merchantController;
  final _noteController = TextEditingController();
  late String _category;
  late DateTime _date;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    _amountController = TextEditingController(
      text: d.amount != null ? d.amount!.toStringAsFixed(2) : '',
    );
    _merchantController = TextEditingController(text: d.merchant ?? '');
    _category = kCategories.contains(d.category) ? d.category! : 'Other';
    final now = DateTime.now();
    // Receipts sometimes OCR into odd dates; don't accept anything in the future
    _date = d.date != null && !d.date!.isAfter(now) ? d.date! : now;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount above zero');
      return;
    }
    final user = SupabaseService.currentUser;
    if (user == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    final merchant = _merchantController.text.trim();
    final note = _noteController.text.trim();

    try {
      await SupabaseService.client.from('transactions').insert({
        'user_id': user.id,
        'amount': amount,
        'category': _category,
        'merchant': merchant.isEmpty ? _category : merchant,
        'note': note.isEmpty ? null : note,
        'date': _date.toIso8601String().split('T')[0],
        'log_method': widget.draft.logMethod,
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = "Couldn't save that. Check your connection and try again.";
        });
      }
      return;
    }

    final xp = await SupabaseService.tryAwardXp(XpReason.log);
    await ref.read(profileProvider.notifier).refresh(user.id);
    if (!mounted) return;

    if (xp != null && xp.leveledUp) {
      await showLevelUpDialog(context, xp.level);
    }
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.draft.logMethod == 'manual' ? 'Add Expense' : 'Check Details',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _amountController,
              autofocus: widget.draft.amount == null,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _merchantController,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Where',
                hintText: 'e.g. Trader Joe\'s',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Category',
              style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCategories.map((c) {
                final selected = c == _category;
                return ChoiceChip(
                  label: Text('${AppColors.categoryEmojis[c] ?? ''} $c'),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = c),
                  selectedColor: AppColors.primary.withAlpha(60),
                  backgroundColor: AppColors.cardBackground,
                  labelStyle: GoogleFonts.inter(
                    color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.navBorder,
                  ),
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined,
                  color: AppColors.textSecondary, size: 20),
              title: Text(
                DateFormatter.formatDate(_date),
                style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
              ),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLength: 140,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                counterText: '',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.expenseRed, fontSize: 13),
              ),
            ],
            const SizedBox(height: 28),
            _saving
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : GradientButton(label: 'Save expense', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
