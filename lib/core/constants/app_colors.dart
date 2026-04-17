import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0B0118);
  static const Color cardBackground = Color(0xFF110225);
  static const Color primary = Color(0xFF7C3AED);
  static const Color accent = Color(0xFFEC4899);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color xpGold = Color(0xFFFBBF24);
  static const Color positive = Color(0xFF34D399);
  static const Color expenseRed = Color(0xFFF87171);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color navBackground = Color(0xFF0D0520);
  static const Color navBorder = Color(0xFF1E0A3C);
  static const Color inactive = Color(0xFF4B5563);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient xpGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0B0118), Color(0xFF110225)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Map<String, Color> categoryColors = {
    'Food': Color(0xFFF87171),
    'Transport': Color(0xFF60A5FA),
    'Shopping': Color(0xFFA78BFA),
    'Entertainment': Color(0xFFFBBF24),
    'Health': Color(0xFF34D399),
    'Utilities': Color(0xFF06B6D4),
    'Other': Color(0xFF9CA3AF),
  };

  static const Map<String, String> categoryEmojis = {
    'Food': '🍔',
    'Transport': '🚗',
    'Shopping': '🛍️',
    'Entertainment': '🎮',
    'Health': '💊',
    'Utilities': '⚡',
    'Other': '📦',
  };
}
