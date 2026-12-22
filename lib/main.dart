import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/theme/app_theme.dart';
import 'package:riodart/features/dashboard/screens/dashboard_screen.dart';
import 'package:riodart/services/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize();
  } catch (_) {
    // Allow app to launch cleanly even if offline or AdMob fails to initialize
  }
  runApp(const RiodartApp());
}

class RiodartApp extends StatefulWidget {
  const RiodartApp({super.key});

  @override
  State<RiodartApp> createState() => _RiodartAppState();
}

class _RiodartAppState extends State<RiodartApp> {
  final AppState _appState = AppState();

  @override
  void dispose() {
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
            themeMode:
                _appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const DashboardShellScreen(),
          );
        },
      ),
    );
  }
}
