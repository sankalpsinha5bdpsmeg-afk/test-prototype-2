import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/theme/app_theme.dart';
import 'package:riodart/features/onboarding/screens/splash_screen.dart';
import 'package:riodart/services/ad_service.dart';
import 'package:riodart/services/app_state.dart';

final ValueNotifier<bool> adsReadyNotifier = ValueNotifier<bool>(false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled error: $error');
    return true;
  };

  runApp(const RiodartApp());

  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      try {
        await MobileAds.instance.initialize();
        adsReadyNotifier.value = true;
        AdService.warmUp();
      } catch (e) {
        debugPrint('AdMob init skipped: $e');
      }
    });
  });
}

class RiodartApp extends StatefulWidget {
  const RiodartApp({super.key});

  @override
  State<RiodartApp> createState() => _RiodartAppState();
}

class _RiodartAppState extends State<RiodartApp> with WidgetsBindingObserver {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appState.reconcileBackgroundTimer();
      _appState.refreshPermissionsAndScreenTime();
      _appState.syncPendingSessions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: _appState,
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          return MaterialApp(
            title: 'Riodart',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const ParabolicScrollBehavior(),
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: _appState.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
