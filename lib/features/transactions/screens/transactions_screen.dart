import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/providers/refresh_providers.dart';
import '../widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  List<TransactionModel> _transactions = [];
  List<TransactionModel> _filtered = [];
  bool _loading = true;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _categories = [
    'All', ...kCategories,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final txs = await SupabaseService.getTransactions(user.id);
      if (mounted) {
        setState(() {
          _transactions = txs;
          _loading = false;
          _applyFilters();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filtered = _transactions.where((t) {
        final matchesCat = _selectedCategory == 'All' || t.category == _selectedCategory;
        final matchesSearch = _searchQuery.isEmpty ||
            t.merchant.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            t.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (t.note?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
        return matchesCat && matchesSearch;
      }).toList();
    });
  }

  Future<void> _delete(TransactionModel t) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await SupabaseService.deleteTransaction(t.id);
      if (!mounted) return;
      setState(() => _transactions.removeWhere((tx) => tx.id == t.id));
      _applyFilters();
      ref.notifyTransactionsChanged();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't delete that one. Try again.")),
      );
    }
  }

  void _showEditSheet(TransactionModel t) {
    final amountController = TextEditingController(text: t.amount.toStringAsFixed(2));
    final merchantController = TextEditingController(text: t.merchant);
    String selectedCategory = t.category;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            top: 24, left: 20, right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inactive,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Edit Transaction',
                style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Amount', prefixText: '\$'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: merchantController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Merchant'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                dropdownColor: AppColors.cardBackground,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Category',
                  labelStyle: TextStyle(color: AppColors.textSecondary),
                ),
                items: kCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setSheetState(() => selectedCategory = v ?? t.category),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountController.text);
                  if (amount == null || amount <= 0) return;
                  final navigator = Navigator.of(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await SupabaseService.updateTransaction(t.id, {
                      'amount': amount,
                      'merchant': merchantController.text.trim(),
                      'category': selectedCategory,
                    });
                    navigator.pop();
                    ref.notifyTransactionsChanged();
                  } catch (_) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text("Couldn't save changes. Try again.")),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, List<TransactionModel>> get _grouped {
    final Map<String, List<TransactionModel>> groups = {};
    for (final t in _filtered) {
      final key = DateFormatter.formatGroupHeader(t.date);
      groups.putIfAbsent(key, () => []).add(t);
    }
    return groups;
  }

  double get _monthlyTotal =>
      _filtered.fold(0, (sum, t) => sum + t.amount);

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionsVersionProvider, (_, __) => _load());
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Transactions',
          style: GoogleFonts.poppins(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppColors.textSecondary, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                          _applyFilters();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) {
                setState(() => _searchQuery = v);
                _applyFilters();
              },
            ),
          ),

          // Category filter pills
          SizedBox(
            height: 42,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final isSelected = cat == _selectedCategory;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedCategory = cat);
                    _applyFilters();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withAlpha(30)
                          : AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.navBorder,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      cat == 'All' ? 'All' : '${AppColors.categoryEmojis[cat] ?? ''} $cat',
                      style: GoogleFonts.inter(
                        color: isSelected ? AppColors.primary : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No transactions found',
                          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 100),
                        itemCount: _buildItems().length,
                        itemBuilder: (context, i) => _buildItems()[i],
                      ),
          ),

          // Monthly total sticky bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: AppColors.navBackground,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_filtered.length} transactions',
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                ),
                Text(
                  'Total: ${CurrencyFormatter.format(_monthlyTotal)}',
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildItems() {
    final items = <Widget>[];
    final groups = _grouped;
    for (final entry in groups.entries) {
      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            entry.key,
            style: GoogleFonts.inter(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
      );
      for (final t in entry.value) {
        items.add(TransactionTile(
          transaction: t,
          onDelete: () => _delete(t),
          onTap: () => _showEditSheet(t),
        ));
      }
    }
    return items;
  }
}
