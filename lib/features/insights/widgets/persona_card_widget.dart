import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/milo_painter.dart';

class PersonaData {
  final String name;
  final String tagline;
  final String emoji;
  final Color color;

  const PersonaData({
    required this.name,
    required this.tagline,
    required this.emoji,
    required this.color,
  });
}

const Map<String, PersonaData> kPersonas = {
  'minimalist': PersonaData(
    name: 'The Minimalist',
    tagline: 'Less is more. Every dollar counts.',
    emoji: '🧘',
    color: AppColors.cyan,
  ),
  'foodie': PersonaData(
    name: 'The Foodie',
    tagline: 'Life is too short for bad food!',
    emoji: '🍜',
    color: AppColors.expenseRed,
  ),
  'explorer': PersonaData(
    name: 'The Explorer',
    tagline: 'Adventure awaits, budget wisely!',
    emoji: '✈️',
    color: AppColors.positive,
  ),
  'goal_getter': PersonaData(
    name: 'The Goal Getter',
    tagline: 'Every saving gets you closer.',
    emoji: '🎯',
    color: AppColors.xpGold,
  ),
  'spender': PersonaData(
    name: 'The Spender',
    tagline: 'You live in the moment!',
    emoji: '💸',
    color: AppColors.accent,
  ),
};

class PersonaCardWidget extends StatelessWidget {
  final String personaKey;
  final int? skinId;

  const PersonaCardWidget({
    super.key,
    required this.personaKey,
    this.skinId,
  });

  @override
  Widget build(BuildContext context) {
    final persona = kPersonas[personaKey] ?? kPersonas['minimalist']!;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: persona.color.withAlpha(80),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: persona.color.withAlpha(30),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Gradient top border
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [persona.color, AppColors.primary],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Stack(
                  children: [
                    MiloWidget(size: 80, skinId: skinId ?? 0),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Text(persona.emoji, style: const TextStyle(fontSize: 20)),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        persona.name,
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        persona.tagline,
                        style: GoogleFonts.inter(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sharing coming soon!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    'Share my card',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
