import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';
import 'dart:io' show Platform;
import 'dart:typed_data' show Uint8List;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';

class StatsDataManager extends ChangeNotifier {
  static final StatsDataManager _instance = StatsDataManager._internal();
  factory StatsDataManager() => _instance;
  StatsDataManager._internal();

  // Data variables
  int? _dailyAverageMinutes;
  double? _percentChange;
  List<Map<String, dynamic>> _topApps = [];
  List<Map<String, dynamic>> _weeklyData = [];
  Map<String, Color> _categoryColors = {};
  int _streakDays = 0;

  // Loading state
  bool _isLoading = false;
  String? _error;
  bool _dataLoaded = false;
  DateTime? _lastDataFetch;
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  // Getters
  int? get dailyAverageMinutes => _dailyAverageMinutes;
  double? get percentChange => _percentChange;
  List<Map<String, dynamic>> get topApps => _topApps;
  List<Map<String, dynamic>> get weeklyData => _weeklyData;
  Map<String, Color> get categoryColors => _categoryColors;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get dataLoaded => _dataLoaded;
  int get streakDays => _streakDays;

  static const MethodChannel _channel =
      MethodChannel('com.example.time_tortoise/usage_stats');

  // Initialize background loading
  void initialize() {
    _ensureInstallAndStreak();
    _loadStatsDataInBackground();
  }

  // Load data in background
  Future<void> _loadStatsDataInBackground(
      {AppLocalizations? localizations}) async {
    // Check if we have cached data that's still valid
    if (_dataLoaded && _lastDataFetch != null) {
      final timeSinceLastFetch = DateTime.now().difference(_lastDataFetch!);
      if (timeSinceLastFetch < _cacheValidDuration) {
        return; // Use cached data
      }
    }

    // Update streak immediately, independent of heavy stats
    await _ensureInstallAndStreak();

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _fetchStatsData(localizations: localizations);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Force refresh
  Future<void> refreshData({AppLocalizations? localizations}) async {
    _dataLoaded = false;
    _lastDataFetch = null;
    await _ensureInstallAndStreak();
    await _loadStatsDataInBackground(localizations: localizations);
  }

  Future<void> _ensureInstallAndStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      int? installMs = prefs.getInt('install_date_ms');
      if (installMs == null || installMs <= 0) {
        await prefs.setInt('install_date_ms', today.millisecondsSinceEpoch);
        installMs = today.millisecondsSinceEpoch;
      }
      final installDate = DateTime.fromMillisecondsSinceEpoch(installMs);
      final installDay =
          DateTime(installDate.year, installDate.month, installDate.day);
      final days = today.difference(installDay).inDays + 1;
      _streakDays = days.clamp(1, 1000000);
      // Optionally store last_seen for future logic
      await prefs.setInt('last_seen_date_ms', today.millisecondsSinceEpoch);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _fetchStatsData({AppLocalizations? localizations}) async {
    if (!Platform.isAndroid) return;

    DateTime now = DateTime.now();
    List<int> dailyTotals = [];
    Map<String, int> appUsageTotals = {};
    Map<String, String> appNames = {};
    Map<String, Uint8List?> appIcons = {};

    // Fetch current week data
    List<Map<String, dynamic>> weeklyData = [];
    Map<String, int> categoryTotals = {};

    for (int i = 0; i < 7; i++) {
      DateTime dayStart =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      DateTime dayEnd = dayStart.add(const Duration(days: 1));
      List<UsageInfo> usageInfos =
          await UsageStats.queryUsageStats(dayStart, dayEnd);

      int totalMinutes = 0;
      Map<String, double> dayUsage = {};

      for (var info in usageInfos) {
        if (info.packageName != null && info.totalTimeInForeground != null) {
          // Filter out system apps and launchers for more accurate stats
          if (_shouldIncludeApp(info.packageName!)) {
            int minutes =
                ((int.tryParse(info.totalTimeInForeground!) ?? 0) / 60000)
                    .round();
            totalMinutes += minutes;
            appUsageTotals[info.packageName!] =
                (appUsageTotals[info.packageName!] ?? 0) + minutes;
            appNames[info.packageName!] = info.packageName!;

            // Categorize app and add to day usage
            String category =
                _categorizeApp(info.packageName!, localizations: localizations);
            dayUsage[category] = (dayUsage[category] ?? 0) +
                (minutes / 60.0); // Convert to hours
            categoryTotals[category] =
                (categoryTotals[category] ?? 0) + minutes;

            // Fetch the real app icon using the custom MethodChannel
            if (!appIcons.containsKey(info.packageName!)) {
              try {
                final iconResult = await _channel.invokeMethod(
                    'getAppIconBytes', {'packageName': info.packageName});
                if (iconResult != null && iconResult is Uint8List) {
                  appIcons[info.packageName!] = iconResult;
                } else if (iconResult != null && iconResult is List) {
                  appIcons[info.packageName!] =
                      Uint8List.fromList(List<int>.from(iconResult));
                }
              } catch (_) {}
            }
          }
        }
      }
      dailyTotals.add(totalMinutes);

      // Add day data to weekly data (in reverse order to show current week properly)
      weeklyData.insert(0, {
        'day': _getDayLabel(dayStart.weekday),
        'usage': dayUsage,
      });
    }

    // Generate colors for categories
    Map<String, Color> categoryColors = {};
    List<Color> colors = [
      Colors.blueAccent,
      Colors.orangeAccent,
      Colors.greenAccent,
      Colors.purpleAccent,
      Colors.redAccent,
      Colors.tealAccent,
    ];

    int colorIndex = 0;
    for (String category in categoryTotals.keys) {
      categoryColors[category] = colors[colorIndex % colors.length];
      colorIndex++;
    }

    // Calculate current week average (this is actually weekly average, not daily)
    int currentWeekAvg = dailyTotals.isNotEmpty
        ? (dailyTotals.reduce((a, b) => a + b) / dailyTotals.length).round()
        : 0;

    // Fetch previous week (for percent change)
    List<int> prevWeekTotals = [];
    for (int i = 7; i < 14; i++) {
      DateTime dayStart =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      DateTime dayEnd = dayStart.add(const Duration(days: 1));
      List<UsageInfo> usageInfos =
          await UsageStats.queryUsageStats(dayStart, dayEnd);
      int totalMinutes = 0;
      for (var info in usageInfos) {
        if (info.packageName != null && info.totalTimeInForeground != null) {
          // Use same filtering for previous week calculation
          if (_shouldIncludeApp(info.packageName!)) {
            totalMinutes +=
                ((int.tryParse(info.totalTimeInForeground!) ?? 0) / 60000)
                    .round();
          }
        }
      }
      prevWeekTotals.add(totalMinutes);
    }
    int prevWeekAvg = prevWeekTotals.isNotEmpty
        ? (prevWeekTotals.reduce((a, b) => a + b) / prevWeekTotals.length)
            .round()
        : 0;

    // Calculate percentage change (positive = increase, negative = decrease)
    double? percentChange;
    if (prevWeekAvg > 0) {
      percentChange = ((currentWeekAvg - prevWeekAvg) / prevWeekAvg) * 100;
    }

    // Get top 5 apps by usage
    final sortedApps = appUsageTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topApps = sortedApps.take(5).map((entry) {
      final packageName = entry.key;
      return {
        'packageName': packageName,
        'minutes': entry.value,
        'name': appNames[packageName] ?? packageName,
        'iconBytes': appIcons[packageName],
      };
    }).toList();

    // Update data
    _dailyAverageMinutes = currentWeekAvg;
    _percentChange = percentChange;
    _topApps = topApps;
    _weeklyData = weeklyData;
    _categoryColors = categoryColors;
    _isLoading = false;
    _dataLoaded = true;
    _lastDataFetch = DateTime.now();
    notifyListeners();
  }

  String _categorizeApp(String packageName, {AppLocalizations? localizations}) {
    // Simple categorization based on package name
    if (packageName.contains('whatsapp') ||
        packageName.contains('facebook') ||
        packageName.contains('instagram') ||
        packageName.contains('twitter') ||
        packageName.contains('snapchat') ||
        packageName.contains('tiktok') ||
        packageName.contains('telegram')) {
      return localizations?.social ?? 'Social';
    } else if (packageName.contains('game') ||
        packageName.contains('play') ||
        packageName.contains('candy') ||
        packageName.contains('puzzle')) {
      return localizations?.games ?? 'Games';
    } else if (packageName.contains('chrome') ||
        packageName.contains('browser') ||
        packageName.contains('safari') ||
        packageName.contains('firefox')) {
      return localizations?.browsing ?? 'Browsing';
    } else if (packageName.contains('youtube') ||
        packageName.contains('netflix') ||
        packageName.contains('spotify') ||
        packageName.contains('prime') ||
        packageName.contains('disney')) {
      return localizations?.entertainment ?? 'Entertainment';
    } else if (packageName.contains('gmail') ||
        packageName.contains('outlook') ||
        packageName.contains('mail')) {
      return localizations?.communication ?? 'Communication';
    } else {
      return localizations?.other ?? 'Other';
    }
  }

  String _getDayLabel(int weekday) {
    switch (weekday) {
      case 1:
        return 'M';
      case 2:
        return 'T';
      case 3:
        return 'W';
      case 4:
        return 'T';
      case 5:
        return 'F';
      case 6:
        return 'S';
      case 7:
        return 'S';
      default:
        return '';
    }
  }

  bool _shouldIncludeApp(String packageName) {
    // Filter out system apps and launchers for more accurate stats
    List<String> excludedApps = [
      'com.android.systemui',
      'com.android.settings',
      'com.google.android.apps.nexuslauncher',
      'com.android.launcher3',
      'com.android.launcher2',
      'com.sec.android.app.launcher',
      'com.htc.launcher',
      'com.lge.launcher2',
      'com.sonyericsson.home',
      'com.android.phone',
      'com.android.contacts',
      'com.android.calendar',
      'com.android.calculator2',
      'com.android.deskclock',
      'com.android.mms',
      'com.android.vending',
      'com.google.android.packageinstaller',
      'com.android.packageinstaller',
      'com.android.providers.media',
      'com.android.providers.downloads',
      'com.android.providers.telephony',
      'com.android.providers.calendar',
      'com.android.providers.contacts',
      'com.android.providers.settings',
      'com.android.providers.userdictionary',
      'com.android.providers.media.module',
      'com.android.providers.telephony.overlay',
      'com.android.providers.media.overlay',
      'com.android.providers.contacts.overlay',
      'com.android.providers.calendar.overlay',
      'com.android.providers.settings.overlay',
      'com.android.providers.userdictionary.overlay',
      'com.android.providers.downloads.overlay',
      'com.android.providers.media.module.overlay',
      'com.android.providers.telephony.overlay.overlay',
      'com.android.providers.media.overlay.overlay',
      'com.android.providers.contacts.overlay.overlay',
      'com.android.providers.calendar.overlay.overlay',
      'com.android.providers.settings.overlay.overlay',
      'com.android.providers.userdictionary.overlay.overlay',
      'com.android.providers.downloads.overlay.overlay',
      'com.android.providers.media.module.overlay.overlay',
    ];

    return !excludedApps.contains(packageName);
  }
}
