import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:riodart/models/study_models.dart';

class NativeBridge {
  static const MethodChannel _ch = MethodChannel('com.riodart/native');

  static bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  static Future<bool> hasUsagePermission() async {
    if (!_isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('hasUsagePermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openUsageSettings() async {
    if (!_isAndroid) return;
    try {
      await _ch.invokeMethod('openUsageSettings');
    } catch (_) {}
  }

  static Future<bool> hasOverlayPermission() async {
    if (!_isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    if (!_isAndroid) return;
    try {
      await _ch.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  static Future<bool> requestNotificationPermission() async {
    if (!_isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('requestNotificationPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<NativeDayUsage>> getDailyScreenTime(
    List<String> distractingPackages,
  ) async {
    if (!_isAndroid) return const [];
    try {
      final raw = await _ch.invokeMethod<List<dynamic>>(
        'getDailyScreenTime',
        {'distracting': distractingPackages},
      );
      if (raw == null) return const [];
      return raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return NativeDayUsage(
          dateKey: m['date'] as String? ?? '',
          totalMs: (m['totalMs'] as num?)?.toInt() ?? 0,
          distractingMs: (m['distractingMs'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> wasBlockedAppOpened({
    required int startMs,
    required int endMs,
    required List<String> blockedPackages,
  }) async {
    if (!_isAndroid || blockedPackages.isEmpty) return false;
    try {
      return await _ch.invokeMethod<bool>('checkBlockedAppsOpenedSince', {
            'startMs': startMs,
            'endMs': endMs,
            'blocked': blockedPackages,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<InstalledAppEntry>> getInstalledApps() async {
    if (!_isAndroid) return const [];
    try {
      final raw = await _ch.invokeMethod<List<dynamic>>('getInstalledApps');
      if (raw == null) return const [];
      return raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return InstalledAppEntry(
          packageName: m['packageName'] as String? ?? '',
          label: m['label'] as String? ?? '',
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> startTimerService({
    required int endEpochMs,
    required String label,
    required bool isBreak,
  }) async {
    if (!_isAndroid) return;
    try {
      await _ch.invokeMethod('startTimerService', {
        'endEpochMs': endEpochMs,
        'label': label,
        'isBreak': isBreak,
      });
    } catch (_) {}
  }

  static Future<void> stopTimerService() async {
    if (!_isAndroid) return;
    try {
      await _ch.invokeMethod('stopTimerService');
    } catch (_) {}
  }

  static Future<bool> showOverlay({
    required int endEpochMs,
    required bool isBreak,
  }) async {
    if (!_isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('showOverlay', {
            'endEpochMs': endEpochMs,
            'isBreak': isBreak,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> hideOverlay() async {
    if (!_isAndroid) return;
    try {
      await _ch.invokeMethod('hideOverlay');
    } catch (_) {}
  }
}
