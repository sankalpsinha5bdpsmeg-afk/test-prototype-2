import 'package:flutter/services.dart';

/// Flutter's door to the native Android blocker.
class BlockerPlatform {
  static const MethodChannel _channel =
      MethodChannel('com.darkvoyagerlabs.riodart/blocker');

  /// Test call: Android should answer "pong".
  Future<String?> ping() => _channel.invokeMethod<String>('ping');
  Future<List<String>> getBlockedPackages() async {
    final list = await _channel.invokeListMethod<String>('getBlockedPackages');
    return list ?? <String>[];
  }

  Future<void> setBlockedPackages(List<String> packages) =>
      _channel.invokeMethod<void>('setBlockedPackages', {'packages': packages});
  Future<bool> isAccessibilityEnabled() async =>
      await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;

  Future<void> openAccessibilitySettings() =>
      _channel.invokeMethod<void>('openAccessibilitySettings');

  /// {"package": String?, "time": int (ms since 1970)}
  Future<Map<String, dynamic>> getLastForeground() async =>
      await _channel.invokeMapMethod<String, dynamic>('getLastForeground') ??
      <String, dynamic>{};

  Future<bool> isBlockingEnabled() async =>
      await _channel.invokeMethod<bool>('isBlockingEnabled') ?? false;

  Future<void> setBlockingEnabled(bool enabled) =>
      _channel.invokeMethod<void>('setBlockingEnabled', {'enabled': enabled});
}