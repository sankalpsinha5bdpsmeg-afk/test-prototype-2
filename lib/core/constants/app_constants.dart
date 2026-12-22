import 'package:flutter/material.dart';

class AppColors {
  // Dark Palette (matches dark UI & dark logo)
  static const Color darkBg = Color(0xFF0E1D27);
  static const Color darkSurface = Color(0xFF162A37);
  static const Color darkCard = Color(0xFF1B3342);
  static const Color darkMint = Color(0xFFB8EBD0);
  static const Color darkTextPrimary = Color(0xFFEAF7F0);
  static const Color darkTextSecondary = Color(0xFF8EA8B5);

  // Light Palette (matches light logo)
  static const Color lightBg = Color(0xFFFAF9F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF0F4F3);
  static const Color lightNavy = Color(0xFF1A2B3C);
  static const Color lightTeal = Color(0xFF2A8C7D);
  static const Color lightTextSecondary = Color(0xFF5A6D7A);

  // Brand Accents
  static const Color coral = Color(0xFFED553B);
  static const Color timerPurple = Color(0xFF7B61FF);
  static const Color timerPink = Color(0xFFFF59B4);
  static const Color progressStart = Color(0xFF2FA89B);
  static const Color progressEnd = Color(0xFF8FE36A);
  static const Color gold = Color(0xFFF4C542);
}

class SwordMilestone {
  final String name;
  final int targetHours;
  final Color color;

  const SwordMilestone(this.name, this.targetHours, this.color);
}

class AppConstants {
  static const String androidBannerTestAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static const List<SwordMilestone> swordMilestones = [
    SwordMilestone('Wood Sword', 10, Color(0xFFA67C52)),
    SwordMilestone('Iron Sword', 25, Color(0xFFB8C4CC)),
    SwordMilestone('Gold Sword', 40, Color(0xFFF4C542)),
    SwordMilestone('Diamond Sword', 75, Color(0xFF4BE8E0)),
    SwordMilestone('Netherite Sword', 120, Color(0xFF9B72FF)),
  ];

  static const List<String> focusMusicTracks = [
    'Lo-Fi Rain Study',
    'Deep Brown Noise',
    '40Hz Alpha Waves',
    'Midnight Library',
    'Soft Piano Focus',
    'Silent Mode',
  ];
}
