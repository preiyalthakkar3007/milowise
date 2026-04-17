import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../services/voice_parser_service.dart';
import '../../../../core/utils/currency_formatter.dart';

class ParsedChipsWidget extends StatelessWidget {
  final ParsedTransaction parsed;

  const ParsedChipsWidget({super.key, required this.parsed});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        if (parsed.amount != null)
          _Chip(
            label: CurrencyFormatter.format(parsed.amount!),
            color: AppColors.positive,
            icon: Icons.attach_money,
          ),
        if (parsed.merchant != null)
          _Chip(
            label: parsed.merchant!,
            color: AppColors.accent,
            icon: Icons.store,
          ),
        if (parsed.category != null)
          _Chip(
            label: parsed.category!,
            color: AppColors.xpGold,
            icon: Icons.category,
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _Chip({required this.label, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(120), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
