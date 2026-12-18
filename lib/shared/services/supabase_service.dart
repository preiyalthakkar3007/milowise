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
    final today = DateTime.now().toIso8601String().split('T')[0];
    final rows = await client.rpc('award_xp', params: {
      'p_reason': reason.key,
      'p_count': count,
      'p_local_date': today,
    }) as List<dynamic>;
    return XpResult.fromJson(rows.first as Map<String, dynamic>);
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
