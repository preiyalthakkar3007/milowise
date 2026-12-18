import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/transaction_model.dart';
import '../models/profile_model.dart';
import '../models/budget_model.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  // ─── AUTH ───────────────────────────────────────────────────────────────────

  static Future<AuthResponse> signUp(String email, String password) async {
    return await client.auth.signUp(email: email, password: password);
  }

  static Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static User? get currentUser => client.auth.currentUser;

  // ─── PROFILE ────────────────────────────────────────────────────────────────

  static Future<ProfileModel?> getProfile(String userId) async {
    final response = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (response == null) return null;
    return ProfileModel.fromJson(response);
  }

  static Future<void> updateProfile(String userId, Map<String, dynamic> updates) async {
    await client.from('profiles').update(updates).eq('id', userId);
  }

  // ─── TRANSACTIONS ────────────────────────────────────────────────────────────

  static Future<List<TransactionModel>> getTransactions(String userId, {
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    int? limit,
  }) async {
    var query = client.from('transactions').select().eq('user_id', userId);

    if (startDate != null) {
      query = query.gte('date', startDate.toIso8601String().split('T')[0]);
    }
    if (endDate != null) {
      query = query.lte('date', endDate.toIso8601String().split('T')[0]);
    }
    if (category != null && category != 'All') {
      query = query.eq('category', category);
    }

    final queryWithOrder = query.order('date', ascending: false);
    final List<dynamic> response = limit != null
        ? await queryWithOrder.limit(limit)
        : await queryWithOrder;

    return response.map((e) => TransactionModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<TransactionModel> insertTransaction(TransactionModel transaction) async {
    final response = await client
        .from('transactions')
        .insert(transaction.toJson())
        .select()
        .single();
    return TransactionModel.fromJson(response);
  }

  static Future<void> updateTransaction(String id, Map<String, dynamic> updates) async {
    await client.from('transactions').update(updates).eq('id', id);
  }

  static Future<void> deleteTransaction(String id) async {
    await client.from('transactions').delete().eq('id', id);
  }

  static Future<void> bulkInsertTransactions(List<Map<String, dynamic>> transactions) async {
    await client.from('transactions').insert(transactions);
  }

  // ─── BUDGETS ─────────────────────────────────────────────────────────────────

  static Future<List<BudgetModel>> getBudgets(String userId) async {
    final response = await client
        .from('budgets')
        .select()
        .eq('user_id', userId);
    return (response as List).map((e) => BudgetModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> upsertBudget(BudgetModel budget) async {
    await client.from('budgets').upsert(budget.toJson());
  }

  // ─── GAMIFICATION ────────────────────────────────────────────────────────────

  /// Awards XP on the server. Amounts and daily caps live in the award_xp
  /// SQL function, so the app only says what happened.
  static Future<XpResult> awardXp(XpReason reason, {int count = 1}) async {
    final rows = await client.rpc('award_xp', params: {
      'p_reason': reason.key,
      'p_count': count,
      'p_local_date': _today,
    }) as List<dynamic>;
    return XpResult.fromJson(rows.first as Map<String, dynamic>);
  }

  static String get _today => DateTime.now().toIso8601String().split('T')[0];

  static Future<DailyChallenge> getDailyChallenge() async {
    final rows = await client.rpc('get_daily_challenge', params: {
      'p_local_date': _today,
    }) as List<dynamic>;
    return DailyChallenge.fromJson(rows.first as Map<String, dynamic>);
  }

  static Future<XpResult> claimDailyChallenge() async {
    final rows = await client.rpc('claim_daily_challenge', params: {
      'p_local_date': _today,
    }) as List<dynamic>;
    return XpResult.fromJson(rows.first as Map<String, dynamic>);
  }

  static Future<int> countCompletedChallenges() async {
    final rows = await client
        .from('xp_events')
        .select('id')
        .eq('reason', 'challenge') as List<dynamic>;
    return rows.length;
  }

  // ─── SAVER LEAGUE ────────────────────────────────────────────────────────────

  static Future<String> joinLeague() async =>
      await client.rpc('join_league') as String;

  static Future<String> rerollLeagueName() async =>
      await client.rpc('reroll_league_name') as String;

  static Future<void> leaveLeague() async {
    await client.rpc('leave_league');
  }

  static Future<List<LeagueEntry>> getLeague({bool allTime = false}) async {
    final rows = await client.rpc('get_league', params: {
      'p_period': allTime ? 'all' : 'week',
      'p_local_date': _today,
    }) as List<dynamic>;
    return rows.map((r) => LeagueEntry.fromJson(r as Map<String, dynamic>)).toList();
  }

  /// Same as [awardXp] but never throws. Use it right after saving an
  /// expense, where an XP hiccup shouldn't make the save look like it failed.
  static Future<XpResult?> tryAwardXp(XpReason reason, {int count = 1}) async {
    try {
      return await awardXp(reason, count: count);
    } catch (_) {
      return null;
    }
  }
}

enum XpReason {
  dailyOpen('daily_open'),
  log('log'),
  import('import');

  const XpReason(this.key);
  final String key;
}

class XpResult {
  final int xp;
  final int level;
  final int streak;
  final bool leveledUp;

  const XpResult({
    required this.xp,
    required this.level,
    required this.streak,
    required this.leveledUp,
  });

  factory XpResult.fromJson(Map<String, dynamic> json) => XpResult(
        xp: json['xp'] as int,
        level: json['level'] as int,
        streak: json['streak'] as int,
        leveledUp: json['leveled_up'] as bool,
      );
}

class DailyChallenge {
  final String key;
  final bool completed;
  final bool claimed;
  final int reward;

  const DailyChallenge({
    required this.key,
    required this.completed,
    required this.claimed,
    required this.reward,
  });

  factory DailyChallenge.fromJson(Map<String, dynamic> json) => DailyChallenge(
        key: json['challenge'] as String,
        completed: json['completed'] as bool,
        claimed: json['claimed'] as bool,
        reward: json['reward'] as int,
      );

  String get description {
    switch (key) {
      case 'log_3':
        return 'Log 3 expenses today';
      case 'voice':
        return 'Log an expense by voice';
      case 'receipt':
        return 'Scan a receipt';
      case 'note':
        return "Add a note to one of today's expenses";
      case 'two_categories':
        return 'Log expenses in 2 different categories';
      default:
        return 'Log an expense today';
    }
  }
}

class LeagueEntry {
  final int rank;
  final String name;
  final int xp;
  final bool isMe;
  final int players;

  const LeagueEntry({
    required this.rank,
    required this.name,
    required this.xp,
    required this.isMe,
    required this.players,
  });

  factory LeagueEntry.fromJson(Map<String, dynamic> json) => LeagueEntry(
        rank: (json['rank'] as num).toInt(),
        name: json['league_name'] as String,
        xp: (json['xp'] as num).toInt(),
        isMe: json['is_me'] as bool,
        players: (json['players'] as num).toInt(),
      );
}
