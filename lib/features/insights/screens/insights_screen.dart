import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:confetti/confetti.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/providers/refresh_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../widgets/persona_card_widget.dart';
import '../widgets/insight_tile_widget.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  List<TransactionModel> _transactions = [];
  bool _loading = true;
  late ConfettiController _confettiController;
  bool _confettiFired = false;
  int? _leagueRank;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _load();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month - 1, now.day);
      final txs = await SupabaseService.getTransactions(user.id, startDate: start);
      int? rank;
      if (ref.read(profileProvider).valueOrNull?.leagueOptIn ?? false) {
        try {
          final league = await SupabaseService.getLeague();
          rank = league.where((e) => e.isMe).firstOrNull?.rank;
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _transactions = txs;
          _leagueRank = rank;
          _loading = false;
        });
        if (!_confettiFired) {
          _confettiFired = true;
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) _confettiController.play();
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, double> get _categoryTotals {
    final totals = <String, double>{};
    for (final t in _transactions) {
      totals[t.category] = (totals[t.category] ?? 0) + t.amount;
    }
    return totals;
  }

  String get _personaKey {
    if (_categoryTotals.isEmpty) return 'minimalist';
    final topCategory = _categoryTotals.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
    switch (topCategory) {
      case 'Food': return 'foodie';
      case 'Transport': return 'explorer';
      case 'Entertainment': return 'spender';
      case 'Shopping': return 'spender';
      case 'Health': return 'goal_getter';
      default: return 'minimalist';
    }
  }

  double get _totalSpend => _transactions.fold(0, (s, t) => s + t.amount);

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionsVersionProvider, (_, __) => _load());
    final profile = ref.watch(profileProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Insights',
            style: GoogleFonts.poppins(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.cardBackground,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      // Persona section
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        child: Text(
                          'Your Money Persona',
                          style: GoogleFonts.poppins(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      PersonaCardWidget(personaKey: _personaKey, skinId: profile?.skinId),

                      const SizedBox(height: 20),

                      // Stats row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            _StatChip(
                              label: 'Streak',
                              value: '${profile?.activeStreak ?? 0}d',
                              icon: '🔥',
                            ),
                            const SizedBox(width: 8),
                            _StatChip(
                              label: 'League',
                              value: _leagueRank != null ? '#$_leagueRank' : 'Join',
                              icon: '🏆',
                              onTap: () async {
                                await Navigator.of(context).pushNamed('/league');
                                _load();
                              },
                            ),
                            const SizedBox(width: 8),
                            _StatChip(
                              label: 'Level',
                              value: '${profile?.level ?? 1}',
                              icon: '⭐',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Insight tiles
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Text('Insights',
                            style: GoogleFonts.poppins(
                              color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                      ),

                      ..._buildInsights(),

                      const SizedBox(height: 20),

                      // Donut chart
                      if (_categoryTotals.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          child: Text('Spending Breakdown',
                              style: GoogleFonts.poppins(
                                color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                        _buildDonutChart(),
                      ],

                      const SizedBox(height: 20),

                      // Achievement banner
                      _buildAchievementBanner(profile?.activeStreak ?? 0),
                    ],
                  ),
                ),

          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 20,
              colors: const [AppColors.primary, AppColors.accent, AppColors.xpGold, AppColors.cyan],
              emissionFrequency: 0.05,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildInsights() {
    if (_transactions.isEmpty) {
      return [
        const InsightTileWidget(
          title: 'Getting started',
          value: 'Log your first expense!',
          description: 'Tap the mic button to voice-log a transaction.',
          accentColor: AppColors.cyan,
          icon: Icons.mic,
        ),
      ];
    }

    final totals = _categoryTotals;
    final total = _totalSpend;

    // Top category
    final topEntry = totals.entries.reduce((a, b) => a.value > b.value ? a : b);
    final topPct = (topEntry.value / total * 100).toStringAsFixed(0);

    // Weekend vs weekday
    final weekend = _transactions.where((t) =>
        t.date.weekday == DateTime.saturday || t.date.weekday == DateTime.sunday)
        .fold<double>(0, (s, t) => s + t.amount);
    final weekday = total - weekend;

    return [
      InsightTileWidget(
        title: 'Top Category',
        value: '${topEntry.key} ($topPct%)',
        description: 'You spent ${CurrencyFormatter.format(topEntry.value)} on ${topEntry.key} this month.',
        accentColor: AppColors.cyan,
        icon: Icons.pie_chart_outline,
      ),
      InsightTileWidget(
        title: 'Weekend Spending',
        value: CurrencyFormatter.format(weekend),
        description: weekend > weekday / 5
            ? 'You spend more on weekends — try a no-spend Sunday!'
            : 'Great job keeping weekend spending in check!',
        accentColor: AppColors.xpGold,
        icon: Icons.weekend,
      ),
      InsightTileWidget(
        title: 'Monthly Total',
        value: CurrencyFormatter.format(total),
        description: '${_transactions.length} transactions logged this period.',
        accentColor: AppColors.positive,
        icon: Icons.account_balance_wallet_outlined,
      ),
    ];
  }

  Widget _buildDonutChart() {
    final totals = _categoryTotals;
    final total = _totalSpend;
    final sections = totals.entries.map((entry) {
      final pct = entry.value / total;
      return PieChartSectionData(
        value: entry.value,
        color: AppColors.categoryColors[entry.key] ?? AppColors.textSecondary,
        title: pct > 0.08 ? '${(pct * 100).toStringAsFixed(0)}%' : '',
        titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
        radius: 70,
      );
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 180,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 50,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: totals.entries.map((entry) {
                final color = AppColors.categoryColors[entry.key] ?? AppColors.textSecondary;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 10, height: 10,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(
                      '${AppColors.categoryEmojis[entry.key] ?? ''} ${entry.key}',
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementBanner(int streak) {
    String badge;
    String desc;
    if (streak >= 30) {
      badge = '🏆';
      desc = '30-day streak! Legendary saver!';
    } else if (streak >= 7) {
      badge = '🔥';
      desc = '$streak-day streak! Keep it up!';
    } else if (streak >= 3) {
      badge = '⭐';
      desc = '$streak days in a row! Nice work!';
    } else {
      badge = '🌱';
      desc = 'Log daily to grow your streak!';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withAlpha(40), AppColors.accent.withAlpha(20)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withAlpha(60)),
      ),
      child: Row(
        children: [
          Text(badge, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              desc,
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final String icon;

  final VoidCallback? onTap;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(value, style: GoogleFonts.poppins(
              color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
            Text(label, style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 10)),
          ],
        ),
      ),
      ),
    );
  }
}
