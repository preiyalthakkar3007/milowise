import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../../shared/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

class _SkinData {
  final int id;
  final String name;
  final String unlockCondition;
  final String unlockKey;

  const _SkinData({
    required this.id,
    required this.name,
    required this.unlockCondition,
    required this.unlockKey,
  });
}

const List<_SkinData> _skins = [
  _SkinData(id: 0, name: 'Classic Milo', unlockCondition: 'Always unlocked', unlockKey: 'default'),
  _SkinData(id: 1, name: 'Astro Milo', unlockCondition: 'Reach Level 10', unlockKey: 'level10'),
  _SkinData(id: 2, name: 'Chef Milo', unlockCondition: '30-day streak', unlockKey: 'streak30'),
  _SkinData(id: 3, name: 'Ninja Milo', unlockCondition: 'Complete 10 daily challenges', unlockKey: 'challenges10'),
];

final _completedChallengesProvider = FutureProvider.autoDispose<int>(
  (ref) => SupabaseService.countCompletedChallenges(),
);

class WardrobeScreen extends ConsumerWidget {
  const WardrobeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challengesDone = ref.watch(_completedChallengesProvider).valueOrNull ?? 0;
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final currentLevel = profile?.level ?? 1;
    final currentStreak = profile?.activeStreak ?? 0;
    final currentSkinId = profile?.skinId ?? 0;

    bool isSkinUnlocked(int skinId) {
      switch (skinId) {
        case 0: return true;
        case 1: return currentLevel >= 10;
        case 2: return currentStreak >= 30;
        case 3: return challengesDone >= 10;
        default: return false;
      }
    }

    double skinProgress(int skinId) {
      switch (skinId) {
        case 0: return 1.0;
        case 1: return (currentLevel / 10).clamp(0.0, 1.0);
        case 2: return (currentStreak / 30).clamp(0.0, 1.0);
        case 3: return (challengesDone / 10).clamp(0.0, 1.0);
        default: return 0.0;
      }
    }

    Future<void> equipSkin(int skinId) async {
      if (!isSkinUnlocked(skinId)) return;
      final user = SupabaseService.currentUser;
      if (user == null) return;
      await ref.read(profileProvider.notifier).updateSkin(user.id, skinId);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text("Milo's Wardrobe",
            style: GoogleFonts.poppins(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.8,
        ),
        itemCount: _skins.length,
        itemBuilder: (context, i) {
          final skin = _skins[i];
          final unlocked = isSkinUnlocked(skin.id);
          final equipped = currentSkinId == skin.id;
          final progress = skinProgress(skin.id);

          return GestureDetector(
            onTap: unlocked ? () => equipSkin(skin.id) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: equipped
                      ? AppColors.primary
                      : unlocked
                          ? AppColors.navBorder
                          : AppColors.navBorder.withAlpha(80),
                  width: equipped ? 2 : 1,
                ),
                boxShadow: equipped
                    ? [BoxShadow(color: AppColors.primary.withAlpha(60), blurRadius: 12)]
                    : [],
              ),
              child: Opacity(
                opacity: unlocked ? 1.0 : 0.6,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MiloWidget(
                        size: 80,
                        skinId: skin.id,
                        animate: equipped,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        skin.name,
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        skin.unlockCondition,
                        style: GoogleFonts.inter(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      if (equipped)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withAlpha(30),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary.withAlpha(80)),
                          ),
                          child: Text('Equipped',
                            style: GoogleFonts.inter(
                              color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold)),
                        )
                      else if (!unlocked) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: AppColors.navBorder,
                            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(progress * 100).toInt()}%',
                          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 10),
                        ),
                      ] else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.positive.withAlpha(30),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('Tap to equip',
                            style: GoogleFonts.inter(
                              color: AppColors.positive, fontSize: 10)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
