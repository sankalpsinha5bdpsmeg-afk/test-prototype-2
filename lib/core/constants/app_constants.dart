import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Calm Obsidian Dark palette (borderless tonal hierarchy)
  static const Color darkBg = Color(0xFF070D11);
  static const Color darkSurface = Color(0xFF101920);
  static const Color darkSurfaceAlt = Color(0xFF16232C);
  static const Color darkSurfaceElevated = Color(0xFF1C2C37);
  static const Color darkDivider = Color(0xFF1D2D37);
  static const Color darkTextPrimary = Color(0xFFF2F6F5);
  static const Color darkTextSecondary = Color(0xFF8EA3AD);
  static const Color darkMint = Color(0xFFBFE8D1);
  static const Color darkOuterRing = Color(0xFFEEF1F6);
  static const Color darkDart = Color(0xFFF44336);

  // Calm Editorial Light palette (borderless tonal hierarchy)
  static const Color lightBg = Color(0xFFF2F4F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFE9EDE8);
  static const Color lightSurfaceElevated = Color(0xFFE1E7E0);
  static const Color lightDivider = Color(0xFFDCE2DB);
  static const Color lightTextPrimary = Color(0xFF122028);
  static const Color lightTextSecondary = Color(0xFF5D7079);
  static const Color lightTeal = Color(0xFF1B7768);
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

  static const String packageId = 'com.darkvoyagerlabs.riodart';
  static const String studioLabel = 'DARKVOYAGER LABS';

  // Optional backend endpoints passed via --dart-define at build time
  static const String ytdlpApiUrl = String.fromEnvironment('YTDLP_API_URL');
  static const String gameAiUrl = String.fromEnvironment('GAME_AI_URL');

  // Official Google Mobile Ads TEST unit IDs for development/testing
  static const String androidBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String androidNativeAdUnitId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String androidInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const List<String> focusMusicTracks = [
    'Silent Mode',
    'Brown Noise',
    'Pink Noise',
    'Alpha Binaural Beats (10 Hz)',
    'Beta Binaural Beats (18 Hz)',
    'Midnight Rain',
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
