import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/providers/refresh_providers.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../widgets/milo_widget.dart';
import '../widgets/spend_card.dart';
import '../widgets/daily_challenge_widget.dart';
import '../widgets/recent_transactions_widget.dart';
import '../../gamification/widgets/xp_bar_widget.dart';
import '../../gamification/widgets/streak_badge_widget.dart';

const List<String> _challengeTemplates = [
  'Log 3 expenses today',
  'Stay under your food budget',
  'Log an expense using voice',
  'Review your weekly spending',
  'Set a budget for one category',
];

class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback? onViewAllTransactions;

  const HomeScreen({super.key, this.onViewAllTransactions});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<TransactionModel> _recentTransactions = [];
  double _currentMonthTotal = 0;
  double _lastMonthTotal = 0;
  List<double> _sparklineData = [];
  bool _loading = true;
  String _dailyChallenge = 'Log 3 expenses today';

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadDailyChallenge();
  }

  Future<void> _loadDailyChallenge() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final savedDate = prefs.getString('challenge_date');
    if (savedDate != today) {
      final idx = DateTime.now().day % _challengeTemplates.length;
      await prefs.setString('challenge_date', today);
      await prefs.setString('challenge_text', _challengeTemplates[idx]);
    }
    if (mounted) {
      setState(() {
        _dailyChallenge = prefs.getString('challenge_text') ?? _challengeTemplates[0];
      });
    }
  }

  Future<void> _loadData() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    try {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month, 1);
      final lastMonthStart = DateTime(now.year, now.month - 1, 1);
      final lastMonthEnd = DateTime(now.year, now.month, 0);

      final currentTransactions = await SupabaseService.getTransactions(
        user.id,
        startDate: monthStart,
        endDate: now,
      );
      final lastMonthTransactions = await SupabaseService.getTransactions(
        user.id,
        startDate: lastMonthStart,
        endDate: lastMonthEnd,
      );

      final currentTotal =
          currentTransactions.fold<double>(0, (sum, t) => sum + t.amount);
      final lastMonthTotal =
          lastMonthTransactions.fold<double>(0, (sum, t) => sum + t.amount);

      // Build 7-day sparkline
      final sparkline = <double>[];
      for (var i = 6; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final dayTotal = currentTransactions
            .where((t) =>
                t.date.year == day.year &&
                t.date.month == day.month &&
                t.date.day == day.day)
            .fold<double>(0, (sum, t) => sum + t.amount);
        sparkline.add(dayTotal);
      }

      // Daily check-in XP. The server only pays this out once per day, so
      // pull-to-refresh can't farm it.
      try {
        await SupabaseService.awardXp(XpReason.dailyOpen);
      } catch (_) {
        // Not worth blocking the home screen over.
      }
      await ref.read(profileProvider.notifier).loadProfile(user.id);

      if (mounted) {
        setState(() {
          _recentTransactions = currentTransactions;
          _currentMonthTotal = currentTotal;
          _lastMonthTotal = lastMonthTotal;
          _sparklineData = sparkline;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionsVersionProvider, (_, __) => _loadData());
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;

    final monthLabel =
        '${DateFormat('MMMM').format(DateTime.now())} spending';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.cardBackground,
              onRefresh: _loadData,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // XP Bar
                          if (profile != null) XpBarWidget(profile: profile),

                          // Header row
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Good ${_greeting()}, ${profile?.name?.split(' ').first ?? 'Champ'}!',
                                        style: GoogleFonts.poppins(
                                          color: AppColors.textPrimary,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          StreakBadgeWidget(
                                              streak: profile?.activeStreak ?? 0),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withAlpha(30),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                  color: AppColors.primary
                                                      .withAlpha(80)),
                                            ),
                                            child: Text(
                                              'Top 8% Saver',
                                              style: GoogleFonts.inter(
                                                color: AppColors.primary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                HomeMiloWidget(
                                  profile: profile,
                                  budgetUsedPercent: _currentMonthTotal / 2000,
                                ),
                              ],
                            ),
                          ),

                          // Spend card
                          SpendCard(
                            currentAmount: _currentMonthTotal,
                            previousAmount: _lastMonthTotal,
                            sparklineData: _sparklineData,
                            monthLabel: monthLabel,
                          ),

                          // Daily challenge
                          DailyChallengeWidget(challenge: _dailyChallenge),

                          const SizedBox(height: 8),

                          // Recent transactions
                          RecentTransactionsWidget(
                            transactions: _recentTransactions,
                            onViewAll: widget.onViewAllTransactions,
                          ),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
}
