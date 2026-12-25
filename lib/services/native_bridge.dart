import 'package:flutter/services.dart';
import 'package:riodart/models/study_models.dart';

typedef InstalledAppList = List<InstalledAppEntry>;
typedef DailyUsageList = List<DailyUsageNative>;

class PickedTextMaterial {
  final String name;
  final String content;

  const PickedTextMaterial({required this.name, required this.content});
}

class NativeBridge {
  NativeBridge._();

  static const MethodChannel _ch =
      MethodChannel('com.darkvoyagerlabs.riodart/native');

  static Future<bool> hasUsagePermission() async {
    try {
      return await _ch.invokeMethod<bool>('hasUsagePermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openUsageSettings() async {
    try {
      await _ch.invokeMethod<void>('openUsageSettings');
    } catch (_) {}
  }

  static Future<bool> hasOverlayPermission() async {
    try {
      return await _ch.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    try {
      await _ch.invokeMethod<void>('openOverlaySettings');
    } catch (_) {}
  }

  static Future<bool> hasExactAlarmPermission() async {
    try {
      return await _ch.invokeMethod<bool>('hasExactAlarmPermission') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openExactAlarmSettings() async {
    try {
      await _ch.invokeMethod<void>('openExactAlarmSettings');
    } catch (_) {}
  }

  static Future<bool> hasNotificationPermission() async {
    try {
      return await _ch.invokeMethod<bool>('hasNotificationPermission') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> requestNotificationPermission() async {
    try {
      return await _ch.invokeMethod<bool>('requestNotificationPermission') ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> scheduleSessionAlarms(String scheduleJson) async {
    try {
      await _ch.invokeMethod<void>('scheduleSessionAlarms', {
        'scheduleJson': scheduleJson,
      });
    } catch (_) {}
  }

  static Future<void> cancelSessionAlarms() async {
    try {
      await _ch.invokeMethod<void>('cancelSessionAlarms');
    } catch (_) {}
  }

  static Future<void> firePhaseTransition({
    required String runId,
    required int index,
    required String kind,
    required String title,
    required String body,
  }) async {
    try {
      await _ch.invokeMethod<void>('firePhaseTransition', {
        'runId': runId,
        'index': index,
        'kind': kind,
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  static Future<void> showBreakNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _ch.invokeMethod<void>('showBreakNotification', {
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  static Future<void> scheduleDailySwordReminder({
    required String title,
    required String body,
    int hour = 19,
    int minute = 0,
  }) async {
    try {
      await _ch.invokeMethod<void>('scheduleDailySwordReminder', {
        'title': title,
        'body': body,
        'hour': hour,
        'minute': minute,
      });
    } catch (_) {}
  }

  static Future<PickedTextMaterial?> pickTextMaterial() async {
    try {
      final raw =
          await _ch.invokeMapMethod<String, dynamic>('pickTextMaterial');
      if (raw == null) return null;
      final content = raw['content']?.toString() ?? '';
      if (content.trim().isEmpty) return null;
      return PickedTextMaterial(
        name: raw['name']?.toString() ?? 'notes.txt',
        content: content,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> playFocusAudio({
    required String track,
    required double volume,
  }) async {
    try {
      await _ch.invokeMethod<void>('playFocusAudio', {
        'track': track,
        'volume': volume,
      });
    } catch (_) {}
  }

  static Future<void> stopFocusAudio() async {
    try {
      await _ch.invokeMethod<void>('stopFocusAudio');
    } catch (_) {}
  }

  static Future<void> setFocusAudioVolume(double volume) async {
    try {
      await _ch.invokeMethod<void>('setFocusAudioVolume', {'volume': volume});
    } catch (_) {}
  }

  static Future<void> setLauncherIconTheme(String mode) async {
    try {
      await _ch.invokeMethod<void>('setLauncherIconTheme', {'mode': mode});
    } catch (_) {}
  }

  static Future<bool> openExternalUrl(String url) async {
    try {
      return await _ch.invokeMethod<bool>('openExternalUrl', {'url': url}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<InstalledAppList> getInstalledApps() async {
    try {
      final raw = await _ch.invokeListMethod<dynamic>('getInstalledApps');
      if (raw == null) return [];
      return raw
          .whereType()
          .map((m) => InstalledAppEntry(
                packageName: m['packageName']?.toString() ?? '',
                label: m['label']?.toString() ?? '',
              ))
          .where((e) => e.packageName.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<DailyUsageList> getDailyScreenTime(
      List<String> distractingPackages) async {
    try {
      final raw = await _ch.invokeListMethod<dynamic>(
        'getDailyScreenTime',
        {'distracting': distractingPackages},
      );
      if (raw == null) return [];
      return raw
          .whereType()
          .map((m) => DailyUsageNative(
                dateKey: m['date']?.toString() ?? '',
                totalMs: (m['totalMs'] as num?)?.toInt() ?? 0,
                distractingMs: (m['distractingMs'] as num?)?.toInt() ?? 0,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> wasBlockedAppOpened({
    required int startMs,
    required int endMs,
    required List<String> blockedPackages,
  }) async {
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

  static Future<void> startTimerService({
    required int endEpochMs,
    required String label,
    required bool isBreak,
    required int segTotalSec,
    required int sessionTotalSec,
    required int sessionElapsedBeforeSec,
  }) async {
    try {
      await _ch.invokeMethod<void>('startTimerService', {
        'endEpochMs': endEpochMs,
        'label': label,
        'isBreak': isBreak,
        'segTotalSec': segTotalSec,
        'sessionTotalSec': sessionTotalSec,
        'sessionElapsedBeforeSec': sessionElapsedBeforeSec,
      });
    } catch (_) {}
  }

  static Future<void> stopTimerService() async {
    try {
      await _ch.invokeMethod<void>('stopTimerService');
    } catch (_) {}
  }

  static Future<void> showOverlay({
    required int endEpochMs,
    required bool isBreak,
    required int segTotalSec,
    required int sessionTotalSec,
    required int sessionElapsedBeforeSec,
  }) async {
    try {
      await _ch.invokeMethod<void>('showOverlay', {
        'endEpochMs': endEpochMs,
        'isBreak': isBreak,
        'segTotalSec': segTotalSec,
        'sessionTotalSec': sessionTotalSec,
        'sessionElapsedBeforeSec': sessionElapsedBeforeSec,
      });
    } catch (_) {}
  }

  static Future<void> hideOverlay() async {
    try {
      await _ch.invokeMethod<void>('hideOverlay');
    } catch (_) {}
  }
}
