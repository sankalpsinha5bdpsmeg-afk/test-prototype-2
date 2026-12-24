import 'package:flutter/material.dart';

class AppColors {
  // Refined Obsidian / Warm Stone Palette (replaces generic neon gradients)
  static const Color darkBg = Color(0xFF091116);
  static const Color darkSurface = Color(0xFF101C23);
  static const Color darkCard = Color(0xFF16252E);
  static const Color darkBorder = Color(0xFF21343F);
  static const Color darkMint = Color(0xFFC8E6D5);
  static const Color darkTextPrimary = Color(0xFFF2F5F4);
  static const Color darkTextSecondary = Color(0xFF7E939E);

  static const Color lightBg = Color(0xFFF4F5F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFEAECE7);
  static const Color lightBorder = Color(0xFFD9DDD6);
  static const Color lightNavy = Color(0xFF14262E);
  static const Color lightTeal = Color(0xFF1F6E61);
  static const Color lightTextSecondary = Color(0xFF5D6D72);

  // Disciplined accent tokens
  static const Color coral = Color(0xFFD95F4B);
  static const Color progressStart = Color(0xFF3E9E82);
  static const Color progressEnd = Color(0xFFC8E6D5);
  static const Color timerPurple = Color(0xFF5C8FB5);
  static const Color timerPink = Color(0xFFC8E6D5);
  static const Color amber = Color(0xFFC9A14A);
}

class AppConstants {
  // Swap these two IDs with live AdMob IDs after store approval.
  // Manifest app ID lives in .github/workflows/build_android.yml
  static const String androidBannerTestAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static const List<String> focusMusicTracks = [
    'Silent Mode',
    'Brown Noise',
    'Soft Rain',
    'Deep Focus Drone',
    'Library Ambience',
  ];

  static const List<String> commonDistractingPackages = [
    'com.instagram.android',
    'com.google.android.youtube',
    'com.zhiliaoapp.musically',
    'com.snapchat.android',
    'com.twitter.android',
    'com.reddit.frontpage',
    'com.facebook.katana',
    'com.netflix.mediaclient',
    'com.supercell.clashroyale',
    'com.dts.freefireth',
    'com.pubg.imobile',
  ];
}
