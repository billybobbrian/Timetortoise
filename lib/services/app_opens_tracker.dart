import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class AppOpensTracker {
  static const String _lastResetDateKey = 'last_reset_date';
  static const String _opensCountPrefix = 'app_opens_';
  static const MethodChannel _channel =
      MethodChannel('com.example.time_tortoise/app_opens');

  static AppOpensTracker? _instance;
  static AppOpensTracker get instance => _instance ??= AppOpensTracker._();

  AppOpensTracker._();

  /// Get current date as string (YYYY-MM-DD)
  String _getCurrentDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Check if we need to reset counters for new day
  Future<void> _checkAndResetForNewDay() async {
    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateString();
    final lastResetDate = prefs.getString(_lastResetDateKey);

    if (lastResetDate != currentDate) {
      // New day detected, reset all counters
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith(_opensCountPrefix)) {
          await prefs.remove(key);
        }
      }
      await prefs.setString(_lastResetDateKey, currentDate);
      print('App opens counters reset for new day: $currentDate');
    }
  }

  /// Increment app open counter
  Future<void> incrementAppOpens(String packageName) async {
    await _checkAndResetForNewDay();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_opensCountPrefix$packageName';
    final currentCount = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, currentCount + 1);
  }

  /// Get current app opens count for today
  Future<int> getAppOpensToday(String packageName) async {
    await _checkAndResetForNewDay();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_opensCountPrefix$packageName';
    final count = prefs.getInt(key) ?? 0;
    return count;
  }

  /// Get all app opens for today
  Future<Map<String, int>> getAllAppOpensToday() async {
    await _checkAndResetForNewDay();
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final Map<String, int> allOpens = {};

    for (final key in keys) {
      if (key.startsWith(_opensCountPrefix)) {
        final packageName = key.substring(_opensCountPrefix.length);
        final count = prefs.getInt(key) ?? 0;
        allOpens[packageName] = count;
      }
    }

    return allOpens;
  }

  /// Check if app has reached max opens limit
  Future<bool> hasReachedMaxOpens(String packageName) async {
    final prefs = await SharedPreferences.getInstance();
    final maxOpens = prefs.getInt('app_max_opens_$packageName');
    if (maxOpens == null || maxOpens <= 0) return false;

    final currentOpens = await getAppOpensToday(packageName);
    return currentOpens >= maxOpens;
  }

  /// Get max opens limit for an app
  Future<int?> getMaxOpensLimit(String packageName) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('app_max_opens_$packageName');
  }

  /// Debug method to manually increment opens for testing
  Future<void> debugIncrementOpens(String packageName) async {
    await incrementAppOpens(packageName);
    print('DEBUG: Manually incremented opens for $packageName');
  }

  /// Debug method to get all stored data
  Future<void> debugPrintAllData() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    print('=== ALL SHARED PREFERENCES DATA ===');
    for (final key in keys) {
      if (key.contains('app_opens') || key.contains('last_reset')) {
        final value = prefs.get(key);
        print('$key: $value');
      }
    }
    print('====================================');
  }
}
