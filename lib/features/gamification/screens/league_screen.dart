import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';

class _LeaguePlayer {
  final String name;
  final int xp;
  final bool isCurrentUser;

  const _LeaguePlayer({required this.name, required this.xp, this.isCurrentUser = false});
}

class LeagueScreen extends ConsumerWidget {
  const LeagueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final currentXp = profile?.xp ?? 0;
    final currentName = profile?.name ?? 'You';

    final players = <_LeaguePlayer>[
      _LeaguePlayer(name: 'SarahK', xp: currentXp + 420),
      _LeaguePlayer(name: 'MikeT', xp: currentXp + 280),
      _LeaguePlayer(name: 'JennyL', xp: currentXp + 180),
      _LeaguePlayer(name: currentName, xp: currentXp, isCurrentUser: true),
      _LeaguePlayer(name: 'AlexW', xp: (currentXp - 80).clamp(0, 99999)),
      _LeaguePlayer(name: 'ChrisM', xp: (currentXp - 200).clamp(0, 99999)),
      _LeaguePlayer(name: 'KateS', xp: (currentXp - 350).clamp(0, 99999)),
    ]..sort((a, b) => b.xp.compareTo(a.xp));

    final userRank = players.indexWhere((p) => p.isCurrentUser) + 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Saver League',
            style: GoogleFonts.poppins(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Period pills
          Row(
            children: ['This Week', 'All Time'].map((label) => Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: label == 'This Week' ? AppColors.primary.withAlpha(30) : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: label == 'This Week' ? AppColors.primary : AppColors.navBorder,
                ),
              ),
              child: Text(label, style: GoogleFonts.inter(
                color: label == 'This Week' ? AppColors.primary : AppColors.textSecondary,
                fontSize: 13, fontWeight: FontWeight.w500,
              )),
            )).toList(),
          ),

          const SizedBox(height: 24),

          // Podium
          _buildPodium(players.take(3).toList()),

          const SizedBox(height: 24),

          // Full leaderboard
          ...players.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final player = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: player.isCurrentUser
                    ? AppColors.primary.withAlpha(20)
                    : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: player.isCurrentUser
                    ? Border.all(color: AppColors.primary.withAlpha(100), width: 1.5)
                    : null,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text(
                      rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '#$rank',
                      style: TextStyle(
                        color: rank <= 3 ? AppColors.xpGold : AppColors.textSecondary,
                        fontSize: 14, fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary.withAlpha(40),
                    child: Text(
                      player.name[0].toUpperCase(),
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      player.isCurrentUser ? '${player.name} (You)' : player.name,
                      style: GoogleFonts.inter(
                        color: player.isCurrentUser ? AppColors.primary : AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: player.isCurrentUser ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  Text(
                    '${player.xp} XP',
                    style: GoogleFonts.inter(
                      color: AppColors.xpGold,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 24),

          // Your rank summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary.withAlpha(30), AppColors.accent.withAlpha(20)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'You\'re ranked #$userRank in the Saver League! 🏆 Keep logging to climb!',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodium(List<_LeaguePlayer> top3) {
    final heights = [120.0, 90.0, 70.0];
    final podiumColors = [AppColors.xpGold, const Color(0xFFC0C0C0), const Color(0xFFCD7F32)];
    final ranks = ['🥇', '🥈', '🥉'];
    final order = top3.length >= 3 ? [1, 0, 2] : [0]; // 2nd, 1st, 3rd visually

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: order.map((i) {
          if (i >= top3.length) return const SizedBox(width: 80);
          final player = top3[i];
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(player.name, style: GoogleFonts.inter(
                  color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w500),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(ranks[i], style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 4),
                Text('${player.xp} XP', style: GoogleFonts.inter(
                  color: podiumColors[i], fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  height: heights[i],
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: podiumColors[i].withAlpha(40),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    border: Border.all(color: podiumColors[i].withAlpha(80)),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
