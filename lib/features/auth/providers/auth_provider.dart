import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/profile_model.dart';
import '../../../shared/services/supabase_service.dart';

// Current user stream
final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  return SupabaseService.currentUser;
});

// Profile provider
class ProfileNotifier extends StateNotifier<AsyncValue<ProfileModel?>> {
  ProfileNotifier() : super(const AsyncValue.loading());

  Future<void> loadProfile(String userId) async {
    state = const AsyncValue.loading();
    try {
      final profile = await SupabaseService.getProfile(userId);
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateSkin(String userId, int skinId) async {
    await SupabaseService.updateProfile(userId, {'skin_id': skinId});
    final profile = state.valueOrNull;
    if (profile != null) {
      state = AsyncValue.data(profile.copyWith(skinId: skinId));
    }
  }

  Future<void> updateMonthlyBudget(String userId, double amount) async {
    await SupabaseService.updateProfile(userId, {'monthly_budget': amount});
    final profile = state.valueOrNull;
    if (profile != null) {
      state = AsyncValue.data(profile.copyWith(monthlyBudget: amount));
    }
  }

  Future<void> refresh(String userId) async {
    await loadProfile(userId);
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, AsyncValue<ProfileModel?>>((ref) {
  return ProfileNotifier();
});
