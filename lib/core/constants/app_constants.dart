import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Dark Botanical Obsidian palette
  static const Color darkBg = Color(0xFF091116);
  static const Color darkSurface = Color(0xFF111D24);
  static const Color darkSurfaceAlt = Color(0xFF162630);
  static const Color darkBorder = Color(0xFF213643);
  static const Color darkTextPrimary = Color(0xFFF1F5F4);
  static const Color darkTextSecondary = Color(0xFF93A8B1);
  static const Color darkMint = Color(0xFFBFE8D1);
  static const Color darkOuterRing = Color(0xFFEEF1F6);
  static const Color darkDart = Color(0xFFF44336);

  // Calm Editorial Light palette
  static const Color lightBg = Color(0xFFF5F6F3);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFECF0EC);
  static const Color lightBorder = Color(0xFFDCE3DD);
  static const Color lightTextPrimary = Color(0xFF13222B);
  static const Color lightTextSecondary = Color(0xFF5D717A);
  static const Color lightTeal = Color(0xFF1E7B6C);
  static const Color lightOuterRing = Color(0xFF1C2A3A);
  static const Color lightDart = Color(0xFFE0523B);

  // Semantic accents
  static const Color coral = Color(0xFFE45740);
  static const Color amber = Color(0xFFF0B44C);
  static const Color gold = Color(0xFFF5C84B);
  static const Color silver = Color(0xFFC4D1DA);
  static const Color bronze = Color(0xFFD08C58);
}

class AppConstants {
  AppConstants._();

  // Google AdMob official test banner unit ID (replace with live unit ID before store release)
  static const String androidBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static const List<String> focusMusicTracks = [
    'Silent Mode',
    'Midnight Rain',
    'Warm Brown Noise',
    'Forest Cabin',
    'Deep Library',
  ];

  static const List<String> heardFromOptions = [
    'Instagram / Reels',
    'YouTube',
    'Friends / Classmates',
    'Play Store Search',
    'Reddit / Forum',
    'Other',
  ];

  static const List<String> classOptions = [
    'Class 6',
    'Class 7',
    'Class 8',
    'Class 9',
    'Class 10',
    'Class 11',
    'Class 12',
    'College / Dropper',
    'Others',
  ];

  static const List<String> boardOptions = [
    'ICSE',
    'CBSE',
    'State Board',
    'IB / IGCSE',
    'Other',
  ];

  static const List<String> examOptions = [
    'School Finals',
    'Board Exams',
    'JEE',
    'NEET',
    'CUET',
    'Olympiads',
    'UPSC / Govt',
    'CAT / GATE',
    'Self Learning',
  ];

  static const List<String> studyFrequencyOptions = [
    'Rarely / before exams',
    '2–3 days a week',
    'Almost every day',
    'Every single day',
  ];

  static const List<String> singleGoOptions = [
    'Under 15 mins',
    '15–30 mins',
    '30–60 mins',
    '1–2 hours',
    '2+ hours',
  ];

  static const List<String> distractionOptions = [
    'Instagram / Reels',
    'YouTube Shorts',
    'Gaming',
    'Messaging / Chats',
    'Daydreaming',
    'Procrastination',
    'Lack of direction',
    'Fatigue',
  ];

  static const List<String> phoneUsageOptions = [
    'Under 2 hours',
    '2–4 hours',
    '4–6 hours',
    '6–8 hours',
    '8+ hours',
  ];
}
