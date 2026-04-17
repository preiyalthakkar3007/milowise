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

  static Future<void> upsertProfile(ProfileModel profile) async {
    await client.from('profiles').upsert(profile.toJson());
  }

  static Future<void> updateProfile(String userId, Map<String, dynamic> updates) async {
    await client.from('profiles').update(updates).eq('id', userId);
  }

  static Future<ProfileModel> createProfile(String userId, {String? name}) async {
    final profile = ProfileModel(
      id: userId,
      name: name,
      createdAt: DateTime.now(),
    );
    await client.from('profiles').insert(profile.toJson());
    return profile;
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

  /// Returns the new level if a level-up occurred, otherwise null.
  static Future<int?> addXp(String userId, int xpAmount) async {
    final profile = await getProfile(userId);
    if (profile == null) return null;
    final newXp = profile.xp + xpAmount;
    final newLevel = (newXp ~/ 500) + 1;
    await updateProfile(userId, {'xp': newXp, 'level': newLevel});
    return newLevel > profile.level ? newLevel : null;
  }

  static Future<void> updateStreak(String userId) async {
    final profile = await getProfile(userId);
    if (profile == null) return;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (profile.lastLogDate != null) {
      final lastDate = DateTime(
        profile.lastLogDate!.year,
        profile.lastLogDate!.month,
        profile.lastLogDate!.day,
      );
      final diff = todayDate.difference(lastDate).inDays;
      if (diff == 0) return; // Already logged today
      if (diff == 1) {
        // Consecutive day
        await updateProfile(userId, {
          'streak': profile.streak + 1,
          'last_log_date': todayDate.toIso8601String().split('T')[0],
        });
      } else {
        // Streak broken
        await updateProfile(userId, {
          'streak': 1,
          'last_log_date': todayDate.toIso8601String().split('T')[0],
        });
      }
    } else {
      await updateProfile(userId, {
        'streak': 1,
        'last_log_date': todayDate.toIso8601String().split('T')[0],
      });
    }
  }
}
