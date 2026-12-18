import 'package:flutter/material.dart';
import '../../../../shared/widgets/milo_painter.dart';
import '../../../../shared/models/profile_model.dart';

class HomeMiloWidget extends StatelessWidget {
  final ProfileModel? profile;
  final double budgetUsedPercent;
  final bool milestoneHit;

  const HomeMiloWidget({
    super.key,
    this.profile,
    this.budgetUsedPercent = 0,
    this.milestoneHit = false,
  });

  MiloMood get _mood {
    if (milestoneHit) return MiloMood.excited;
    if (budgetUsedPercent >= 0.8) return MiloMood.worried;
    return MiloMood.happy;
  }

  String get _message {
    if (milestoneHit) return "You hit a milestone! 🎉 Milo is SO proud!";
    if (budgetUsedPercent > 1) {
      return "We went over budget this month 😰 Let's slow down a bit.";
    }
    if (budgetUsedPercent >= 0.9) {
      return "Uh oh... budget almost full! 😰 Be careful!";
    }
    if (budgetUsedPercent >= 0.8) {
      return "80% of the budget is gone already ⚠️";
    }
    final streak = profile?.activeStreak ?? 0;
    if (streak >= 7) return "$streak day streak! Keep going! 🔥";
    return "Hey! You're doing great this month 🐾";
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MiloWidget(
          size: 80,
          mood: _mood,
          skinId: profile?.skinId ?? 0,
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: MiloSpeechBubble(message: _message),
        ),
      ],
    );
  }
}
