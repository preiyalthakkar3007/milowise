import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/services/reminder_service.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/providers/refresh_providers.dart';
import '../../../shared/widgets/budget_dialog.dart';
import '../../../shared/widgets/level_up_dialog.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../widgets/milo_widget.dart';
import '../widgets/spend_card.dart';
import '../widgets/daily_challenge_widget.dart';
import '../widgets/recent_transactions_widget.dart';
import '../../gamification/widgets/xp_bar_widget.dart';
import '../../gamification/widgets/streak_badge_widget.dart';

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
  DailyChallenge? _challenge;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Checks today's challenge and collects the XP as soon as it's done.
  Future<void> _loadChallenge() async {
    try {
      var challenge = await SupabaseService.getDailyChallenge();
      if (challenge.completed && !challenge.claimed) {
        final xp = await SupabaseService.claimDailyChallenge();
        challenge = DailyChallenge(
          key: challenge.key,
          completed: true,
          claimed: true,
          reward: challenge.reward,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Daily challenge done! +${challenge.reward} XP')),
          );
          if (xp.leveledUp) await showLevelUpDialog(context, xp.level);
        }
      }
      if (mounted) setState(() => _challenge = challenge);
    } catch (_) {
      // Leave the card hidden if this fails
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
      await SupabaseService.tryAwardXp(XpReason.dailyOpen);
      await _loadChallenge();

      // Push tonight's reminder to tomorrow if they've already logged
      final loggedToday = currentTransactions.any((t) =>
          t.date.year == now.year && t.date.month == now.month && t.date.day == now.day);
      ReminderService.sync(loggedToday: loggedToday).ignore();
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
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                HomeMiloWidget(
                                  profile: profile,
                                  budgetUsedPercent: profile?.monthlyBudget != null
                                      ? _currentMonthTotal / profile!.monthlyBudget!
                                      : 0,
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
                            budget: profile?.monthlyBudget,
                            onEditBudget: () => showBudgetDialog(
                              context,
                              ref,
                              current: profile?.monthlyBudget,
                            ),
                          ),

                          // Daily challenge
                          if (_challenge != null)
                            DailyChallengeWidget(
                              challenge: _challenge!.description,
                              xpReward: _challenge!.reward,
                              completed: _challenge!.completed,
                            ),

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
