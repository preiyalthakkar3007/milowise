import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../auth/providers/auth_provider.dart';

class LeagueScreen extends ConsumerStatefulWidget {
  const LeagueScreen({super.key});

  @override
  ConsumerState<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends ConsumerState<LeagueScreen> {
  bool _allTime = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<LeagueEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await SupabaseService.getLeague(allTime: _allTime);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = "Couldn't load the league. Pull down to try again.";
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    final user = SupabaseService.currentUser;
    if (user == null || _busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await ref.read(profileProvider.notifier).refresh(user.id);
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Something went wrong. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text('Leave the league?'),
        content: const Text(
          "You'll disappear from the leaderboard. Your XP stays, and you can rejoin any time.",
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Stay')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true) await _run(SupabaseService.leaveLeague);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final joined = profile?.leagueOptIn ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Saver League',
            style: GoogleFonts.poppins(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        actions: [
          if (joined)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
              color: AppColors.cardBackground,
              onSelected: (v) {
                if (v == 'name') _run(() => SupabaseService.rerollLeagueName());
                if (v == 'leave') _confirmLeave();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'name', child: Text('Get a new name')),
                PopupMenuItem(value: 'leave', child: Text('Leave the league')),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.cardBackground,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!joined)
              _JoinCard(
                  busy: _busy,
                  onJoin: () => _run(() => SupabaseService.joinLeague())),
            if (joined && profile?.leagueName != null)
              _YourNameRow(name: profile!.leagueName!),
            const SizedBox(height: 16),
            _PeriodToggle(
              allTime: _allTime,
              onChanged: (v) {
                setState(() => _allTime = v);
                _load();
              },
            ),
            const SizedBox(height: 24),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.expenseRed))
            else if (_entries.isEmpty)
              Text(
                'Nobody has joined yet. Be the first!',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              )
            else ...[
              if (_entries.length >= 3) ...[
                _Podium(top3: _entries.take(3).toList()),
                const SizedBox(height: 24),
              ],
              ..._entries.map((e) => _LeagueRow(entry: e)),
              const SizedBox(height: 16),
              _Summary(entries: _entries, allTime: _allTime, joined: joined),
            ],
          ],
        ),
      ),
    );
  }
}

class _JoinCard extends StatelessWidget {
  final bool busy;
  final VoidCallback onJoin;

  const _JoinCard({required this.busy, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withAlpha(80)),
      ),
      child: Column(
        children: [
          const MiloWidget(size: 80, mood: MiloMood.excited),
          const SizedBox(height: 12),
          Text(
            'Compete with other savers',
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Rank by XP earned each week. You'll get a random name like "
            '"Thrifty Otter 17", so nobody sees your real name or what you spend. '
            'You can leave any time.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 16),
          busy
              ? const CircularProgressIndicator(color: AppColors.primary)
              : GradientButton(label: 'Join the league', onPressed: onJoin),
        ],
      ),
    );
  }
}

class _YourNameRow extends StatelessWidget {
  final String name;

  const _YourNameRow({required this.name});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Playing as ',
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 13)),
        Text(
          name,
          style: GoogleFonts.inter(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  final bool allTime;
  final ValueChanged<bool> onChanged;

  const _PeriodToggle({required this.allTime, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget pill(String label, bool value) {
      final selected = allTime == value;
      return GestureDetector(
        onTap: () => onChanged(value),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withAlpha(30)
                : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? AppColors.primary : AppColors.navBorder),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Row(children: [pill('This Week', false), pill('All Time', true)]);
  }
}

class _LeagueRow extends StatelessWidget {
  final LeagueEntry entry;

  const _LeagueRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final rank = entry.rank;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: entry.isMe
            ? AppColors.primary.withAlpha(20)
            : AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: entry.isMe
            ? Border.all(color: AppColors.primary.withAlpha(100), width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '#$rank',
              style: TextStyle(
                color: rank <= 3 ? AppColors.xpGold : AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withAlpha(40),
            child: Text(
              entry.name[0],
              style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.isMe ? '${entry.name} (you)' : entry.name,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: entry.isMe ? AppColors.primary : AppColors.textPrimary,
                fontSize: 14,
                fontWeight: entry.isMe ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '${entry.xp} XP',
            style: GoogleFonts.inter(
              color: AppColors.xpGold,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final List<LeagueEntry> entries;
  final bool allTime;
  final bool joined;

  const _Summary(
      {required this.entries, required this.allTime, required this.joined});

  @override
  Widget build(BuildContext context) {
    final me = entries.where((e) => e.isMe).firstOrNull;
    final players = entries.first.players;
    final String text;
    if (!joined || me == null) {
      text = '$players ${players == 1 ? 'saver' : 'savers'} in the league';
    } else if (me.rank == 1) {
      text = "You're #1 ${allTime ? 'of all time' : 'this week'}! 🏆";
    } else {
      final above = entries.lastWhere((e) => e.rank < me.rank);
      final gap = above.xp - me.xp + 1;
      text = "You're #${me.rank} of $players. $gap XP to pass ${above.name}!";
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withAlpha(30),
            AppColors.accent.withAlpha(20)
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final List<LeagueEntry> top3;

  const _Podium({required this.top3});

  @override
  Widget build(BuildContext context) {
    const heights = [120.0, 90.0, 70.0];
    const podiumColors = [
      AppColors.xpGold,
      Color(0xFFC0C0C0),
      Color(0xFFCD7F32)
    ];
    const medals = ['🥇', '🥈', '🥉'];
    const order = [1, 0, 2]; // 2nd, 1st, 3rd left to right

    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: order.map((i) {
          final player = top3[i];
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  player.name,
                  style: GoogleFonts.inter(
                    color:
                        player.isMe ? AppColors.primary : AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(medals[i], style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 4),
                Text(
                  '${player.xp} XP',
                  style: GoogleFonts.inter(
                    color: podiumColors[i],
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: heights[i],
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: podiumColors[i].withAlpha(40),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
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
