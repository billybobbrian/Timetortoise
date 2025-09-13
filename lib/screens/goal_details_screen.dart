import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:usage_stats/usage_stats.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';

import 'dart:async';

class GoalDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> goal;
  final VoidCallback? onGoalUpdated;

  const GoalDetailsScreen({
    super.key,
    required this.goal,
    this.onGoalUpdated,
  });

  @override
  _GoalDetailsScreenState createState() => _GoalDetailsScreenState();
}

class _GoalDetailsScreenState extends State<GoalDetailsScreen>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _todayAppUsage = [];
  bool _loadingUsage = false;
  String? _usageError;
  int _targetMinutes = 180; // Default 3 hours

  int _refreshKey = 0; // Simple refresh mechanism
  // Removed cache - now always reading fresh data

  Color _opensColor(int current, int max) {
    if (max <= 0) return Colors.grey;
    final ratio = max > 0 ? (current / max) : 0.0;
    if (ratio < 0.5) return Colors.green;
    if (ratio < 0.8) return Colors.orange;
    return Colors.red;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedGoal();
    _loadUsageData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && mounted) {
      // Only refresh when explicitly resumed and component is still mounted
      _loadUsageData();
    }
  }

  void _forceRefresh() {
    if (mounted) {
      setState(() {
        _refreshKey++;
        print('🔄 Force refresh: new key = $_refreshKey'); // Debug
      });
    }
  }

  // Removed complex tracker - using simple SharedPreferences now

  Future<void> _loadSavedGoal() async {
    final prefs = await SharedPreferences.getInstance();
    final savedGoal = prefs.getInt('daily_screen_time_goal');
    if (savedGoal != null) {
      setState(() {
        _targetMinutes = savedGoal;
      });
    }
  }

  Future<void> _saveGoal(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_screen_time_goal', minutes);
  }

  int get _totalScreenTime {
    if (_todayAppUsage.isEmpty) return 0;
    return _todayAppUsage.fold<int>(
        0, (sum, app) => sum + (app['minutes'] as int));
  }

  double get _screenTimeProgress =>
      _targetMinutes > 0 ? _totalScreenTime / _targetMinutes : 0.0;

  String _createReadableAppName(String packageName) {
    // Handle launcher apps specifically
    if (_isLauncherApp(packageName)) {
      if (packageName == 'com.google.android.apps.nexuslauncher')
        return 'Home Screen (Pixel)';
      if (packageName == 'com.android.launcher3') return 'Home Screen';
      if (packageName == 'com.oneplus.launcher') return 'Home Screen (OnePlus)';
      if (packageName == 'com.samsung.android.app.launcher')
        return 'Home Screen (Samsung)';
      if (packageName == 'com.huawei.android.launcher')
        return 'Home Screen (Huawei)';
      if (packageName == 'com.miui.home') return 'Home Screen (MIUI)';
      if (packageName == 'com.sonymobile.home') return 'Home Screen (Sony)';
      if (packageName == 'com.lge.launcher3') return 'Home Screen (LG)';
      if (packageName == 'com.htc.launcher') return 'Home Screen (HTC)';
      if (packageName == 'com.teslacoilsw.launcher')
        return 'Home Screen (Nova)';
      return 'Home Screen'; // Generic launcher fallback
    }

    // Handle common package name patterns to create readable names
    if (packageName == 'com.android.chrome') return 'Chrome';
    if (packageName == 'com.google.android.googlequicksearchbox')
      return 'Google';
    if (packageName == 'com.google.android.gm') return 'Gmail';
    if (packageName == 'com.facebook.katana') return 'Facebook';
    if (packageName == 'com.instagram.android') return 'Instagram';
    if (packageName == 'com.whatsapp') return 'WhatsApp';
    if (packageName == 'com.spotify.music') return 'Spotify';
    if (packageName == 'com.netflix.mediaclient') return 'Netflix';
    if (packageName == 'com.youtube.android') return 'YouTube';
    if (packageName == 'com.tiktok.lite.go') return 'TikTok Lite';
    if (packageName == 'com.zhiliaoapp.musically') return 'TikTok';
    if (packageName == 'com.twitter.android') return 'Twitter';
    if (packageName == 'com.snapchat.android') return 'Snapchat';
    if (packageName == 'com.discord') return 'Discord';

    // Generic fallback: take the last part of package name and capitalize
    List<String> parts = packageName.split('.');
    if (parts.isNotEmpty) {
      String lastPart = parts.last;
      // Remove common prefixes/suffixes
      lastPart = lastPart.replaceAll(RegExp(r'^(android|app|client)$'), '');
      if (lastPart.isNotEmpty) {
        return lastPart.substring(0, 1).toUpperCase() + lastPart.substring(1);
      }
    }

    return packageName; // Ultimate fallback
  }

  bool _shouldExcludeApp(String packageName) {
    // Filter out system apps that don't represent meaningful usage
    // NOTE: Launchers are now included for accurate total screen time
    final excludedApps = {
      // System UI and Services
      'com.android.systemui', // System UI
      'android', // Android System
      'com.android.settings', // Settings (brief usage)
      'com.google.android.permissioncontroller', // Permission Controller
      'com.android.vending', // Google Play Store (brief usage for updates)

      // Our own app (to avoid recursive tracking)
      'com.example.time_tortoise',
    };

    return excludedApps.contains(packageName);
  }

  bool _isLauncherApp(String packageName) {
    // Identify launcher apps that should show usage but not have goal options
    final launcherApps = {
      'com.google.android.apps.nexuslauncher', // Pixel Launcher
      'com.android.launcher3', // AOSP Launcher
      'com.oneplus.launcher', // OnePlus Launcher
      'com.samsung.android.app.launcher', // Samsung Launcher
      'com.huawei.android.launcher', // Huawei Launcher
      'com.miui.home', // MIUI Launcher
      'com.sonymobile.home', // Sony Launcher
      'com.lge.launcher3', // LG Launcher
      'com.htc.launcher', // HTC Launcher
      'com.teslacoilsw.launcher', // Nova Launcher
    };

    return launcherApps.contains(packageName) ||
        packageName.endsWith('.launcher') ||
        (packageName.contains('launcher') && packageName.contains('android'));
  }

  Future<void> _loadUsageData() async {
    if (!Platform.isAndroid) return;
    setState(() {
      _loadingUsage = true;
      _usageError = null;
    });

    try {
      DateTime now = DateTime.now();
      DateTime dayStart = DateTime(now.year, now.month, now.day);
      DateTime dayEnd = dayStart.add(const Duration(days: 1));

      List<UsageInfo> usageInfos =
          await UsageStats.queryUsageStats(dayStart, dayEnd);

      Map<String, AppInfo> appInfos = {};
      try {
        List<AppInfo> installedApps = await InstalledApps.getInstalledApps(
          true,
          true,
        );
        for (AppInfo app in installedApps) {
          if (app.packageName != null && app.packageName!.isNotEmpty) {
            appInfos[app.packageName!] = app;
          }
        }
      } catch (e) {
        print('Error loading installed apps: $e');
      }

      // Use Map to deduplicate apps and aggregate usage
      final Map<String, int> appUsage = {};
      final Map<String, String> appNames = {};
      final Map<String, Uint8List?> appIcons = {};

      for (final stat in usageInfos) {
        final packageName = stat.packageName ?? '';
        if (packageName.isNotEmpty && !_shouldExcludeApp(packageName)) {
          final usageTime = stat.totalTimeInForeground ?? '0';
          final minutes = (int.tryParse(usageTime) ?? 0) ~/ 60000;
          if (minutes > 0) {
            appUsage[packageName] = (appUsage[packageName] ?? 0) + minutes;
            // Use friendly app name if available, else create a readable name from package name
            String displayName = appInfos[packageName]?.name ?? '';
            if (displayName.isEmpty || displayName == packageName) {
              // Create a more readable name from package name
              displayName = _createReadableAppName(packageName);
            }
            appNames[packageName] = displayName;

            // Fetch app icon
            if (!appIcons.containsKey(packageName)) {
              try {
                final iconResult = await const MethodChannel(
                        'com.example.time_tortoise/usage_stats')
                    .invokeMethod(
                        'getAppIconBytes', {'packageName': packageName});
                if (iconResult != null && iconResult is Uint8List) {
                  appIcons[packageName] = iconResult;
                } else if (iconResult != null && iconResult is List) {
                  appIcons[packageName] =
                      Uint8List.fromList(List<int>.from(iconResult));
                }
              } catch (_) {}
            }
          }
        }
      }

      final List<Map<String, dynamic>> processedUsage = [];
      for (final entry in appUsage.entries) {
        final packageName = entry.key;
        final minutes = entry.value;
        processedUsage.add({
          'name': appNames[packageName] ?? packageName,
          'packageName': packageName,
          'minutes': minutes,
          'iconBytes': appIcons[packageName],
          'icon': Icons.apps,
          'color': Colors.grey[700],
        });
      }

      processedUsage.sort((a, b) => b['minutes'].compareTo(a['minutes']));

      // Calculate percentages
      final totalMinutes = processedUsage.fold<int>(
          0, (sum, app) => sum + (app['minutes'] as int));
      for (final app in processedUsage) {
        final minutes = app['minutes'] as int;
        app['percentage'] = totalMinutes > 0 ? (minutes / totalMinutes) : 0.0;
      }

      setState(() {
        _todayAppUsage = processedUsage;
        _loadingUsage = false;
      });

      print(
          '📊 Goal Details Screen - Total Screen Time: $totalMinutes minutes');
      print('📊 Goal Details Screen - Apps with usage:');
      for (final entry in appUsage.entries) {
        print('📊 ${entry.key}: ${entry.value} minutes');
      }
    } catch (e) {
      print('Usage stats error: $e');
      setState(() {
        _loadingUsage = false;
        _usageError = e.toString();
      });
    }
  }

  Widget _buildPieChart() {
    if (_todayAppUsage.isEmpty) {
      return const Center(
        child: Text('No usage data available.'),
      );
    }

    return SizedBox(
      height: 220,
      child: PieChart(
        PieChartData(
          sections: _todayAppUsage.take(8).map((app) {
            final total = _totalScreenTime;
            final double pRaw = (app['percentage'] is double)
                ? (app['percentage'] as double)
                : 0.0;
            final double percent = (total == 0)
                ? 0.0
                : (pRaw.isFinite && !pRaw.isNaN)
                    ? (pRaw * 100.0)
                    : 0.0;
            final color = Colors.primaries[
                _todayAppUsage.indexOf(app) % Colors.primaries.length];

            // Set a minimum visible percent (e.g., 3%) for the slice, but keep the real value for the label
            final minPercent = 3.0;
            final displayValue = percent < minPercent && percent > 0
                ? total * minPercent / 100
                : (app['minutes'] as int).toDouble();

            // Position labels outside for small slices, inside for large slices
            final titlePositionOffset = percent < 5 ? 1.2 : 0.6;

            return PieChartSectionData(
              color: color,
              value: displayValue,
              title: '${percent.toStringAsFixed(0)}%',
              radius: 70,
              titleStyle: TextStyle(
                fontSize: percent < 5 ? 11 : 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              titlePositionPercentageOffset: titlePositionOffset,
              borderSide: BorderSide(
                  color: Theme.of(context).scaffoldBackgroundColor, width: 2),
            );
          }).toList(),
          sectionsSpace: 6, // Increased for better separation
          centerSpaceRadius: 40,
        ),
      ),
    );
  }

  String _formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    } else {
      return '${m}m';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.goal['title']),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _refreshKey++;
              });
            },
          )
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loadingUsage
          ? const Center(child: CircularProgressIndicator())
          : _usageError != null
              ? Center(child: Text('Error: $_usageError'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Pie Chart
                      Center(child: _buildPieChart()),
                      const SizedBox(height: 32),

                      // Overall Goal Progress Bar
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_formatMinutes(_totalScreenTime)} / ${_formatMinutes(_targetMinutes)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => _showGoalAdjustmentDialog(),
                                child: const Text('Adjust Goal'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: _screenTimeProgress.clamp(0.0, 1.0),
                            backgroundColor: Colors.grey[300],
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _screenTimeProgress > 1.0
                                  ? Colors.red
                                  : Colors.blue,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // App Usage Details
                      const Text(
                        'App Usage Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      ListView.separated(
                        key: ValueKey(_refreshKey), // This will force rebuild
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _todayAppUsage.length,
                        separatorBuilder: (context, index) => const Divider(),
                        itemBuilder: (context, index) {
                          final app = _todayAppUsage[index];
                          final packageName = app['packageName'] as String;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            leading: app['iconBytes'] != null
                                ? Image.memory(app['iconBytes'],
                                    width: 28, height: 28)
                                : Icon(app['icon'],
                                    color: app['color'], size: 28),
                            title: Text(app['name'],
                                style: const TextStyle(fontSize: 14)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${_formatMinutes(app['minutes'] as int)} • ${(() {
                                      final pr = (app['percentage'] is double)
                                          ? (app['percentage'] as double)
                                          : 0.0;
                                      final v = (pr.isFinite && !pr.isNaN)
                                          ? (pr * 100.0)
                                          : 0.0;
                                      return v.toStringAsFixed(1);
                                    }())}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.primaries[
                                          index % Colors.primaries.length],
                                      fontWeight: FontWeight.bold,
                                    )),
                                const SizedBox(height: 6),
                                FutureBuilder<List<dynamic>>(
                                  key: ValueKey(
                                      '$packageName-$_refreshKey'), // Force rebuild on refresh
                                  future: _getAppGoalInfo(packageName),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData) {
                                      return const Text('Loading...');
                                    }

                                    final data = snapshot.data!;
                                    final savedLimit = data[0] as int?;
                                    final currentOpens = data[1] as int;
                                    final savedMaxOpens = data.length > 2
                                        ? data[2] as int?
                                        : null;

                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Time limit progress bar
                                        if (savedLimit != null &&
                                            savedLimit > 0) ...[
                                          LinearProgressIndicator(
                                            value: (((app['minutes'] as int)
                                                            .toDouble() /
                                                        savedLimit.toDouble())
                                                    .isFinite)
                                                ? ((app['minutes'] as int)
                                                            .toDouble() /
                                                        savedLimit.toDouble())
                                                    .clamp(0.0, 1.0)
                                                : 0.0,
                                            backgroundColor: Colors.grey[300],
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              (app['minutes'] as int) >
                                                      savedLimit
                                                  ? Colors.red
                                                  : Colors.blue,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'App time limit: ${_formatMinutes(savedLimit)}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.blue[600],
                                            ),
                                          ),
                                        ] else ...[
                                          Text(
                                            'App time limit: Not set',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        // Max opens row
                                        if (savedMaxOpens != null &&
                                            savedMaxOpens > 0) ...[
                                          if (currentOpens >= savedMaxOpens)
                                            Row(
                                              children: [
                                                const Icon(Icons.error_outline,
                                                    size: 14,
                                                    color: Colors.red),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Over limit! $currentOpens/$savedMaxOpens',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            )
                                          else
                                            Text(
                                              'Max opens per day: $currentOpens/$savedMaxOpens',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: _opensColor(currentOpens,
                                                    savedMaxOpens),
                                              ),
                                            ),
                                        ] else ...[
                                          const Text(
                                            'Max opens not set yet',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                            trailing: _isLauncherApp(packageName)
                                ? null
                                : const Icon(Icons.arrow_forward_ios, size: 18),
                            onTap: _isLauncherApp(packageName)
                                ? null // No tap action for launcher apps
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AppGoalSettingsScreen(
                                          appName: app['name'],
                                          packageName: packageName,
                                          onLimitUpdated: () {
                                            _forceRefresh();
                                          },
                                        ),
                                      ),
                                    );
                                  },
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }

  Future<List<dynamic>> _getAppGoalInfo(String packageName) async {
    final prefs = await SharedPreferences.getInstance();

    final savedLimit = prefs.getInt('app_limit_$packageName');
    final savedMaxOpens = prefs.getInt('app_max_opens_$packageName');

    int currentOpens = 0;
    try {
      // Prefer native opens (reads directly from FlutterSharedPreferences handled by Android)
      final methodChannel =
          const MethodChannel('com.example.time_tortoise/usage_stats');
      final nativeOpens = await methodChannel.invokeMethod<int>('getAppOpens', {
        'packageName': packageName,
      });
      if (nativeOpens != null) {
        currentOpens = nativeOpens;
      }
    } catch (_) {}

    if (currentOpens == 0) {
      try {
        final key = 'app_opens_$packageName';
        currentOpens = prefs.getInt(key) ?? 0;
        if (currentOpens == 0) {
          currentOpens = prefs.getInt('flutter.app_opens_$packageName') ?? 0;
        }
        print('📖 _getAppGoalInfo FRESH READ $key = $currentOpens'); // Debug
      } catch (e) {
        print('❌ _getAppGoalInfo error: $e'); // Debug
        currentOpens = 0;
      }
    }

    return [savedLimit, currentOpens, savedMaxOpens];
  }

  void _showGoalAdjustmentDialog() {
    int selectedHours = _targetMinutes ~/ 60;
    int selectedMinutes = _targetMinutes % 60;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 300,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Text('Adjust Daily Screen Time Goal',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () async {
                      final totalMinutes = selectedHours * 60 + selectedMinutes;
                      await _saveGoal(totalMinutes);
                      setState(() {
                        _targetMinutes = totalMinutes;
                      });
                      widget.onGoalUpdated?.call();
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    // Hours picker
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedHours),
                        itemExtent: 32,
                        onSelectedItemChanged: (value) {
                          selectedHours = value;
                        },
                        children: List.generate(
                            24, (i) => Center(child: Text('$i h'))),
                      ),
                    ),
                    // Minutes picker (5-minute increments)
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedMinutes ~/ 5),
                        itemExtent: 32,
                        onSelectedItemChanged: (value) {
                          selectedMinutes = value * 5;
                        },
                        children: List.generate(
                            12, (i) => Center(child: Text('${i * 5} m'))),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// App Goal Settings Screen
class AppGoalSettingsScreen extends StatefulWidget {
  final String appName;
  final String packageName;
  final VoidCallback? onLimitUpdated;

  const AppGoalSettingsScreen({
    super.key,
    required this.appName,
    required this.packageName,
    this.onLimitUpdated,
  });

  @override
  _AppGoalSettingsScreenState createState() => _AppGoalSettingsScreenState();
}

class _AppGoalSettingsScreenState extends State<AppGoalSettingsScreen>
    with WidgetsBindingObserver {
  int _dailyTimeLimit = 0;
  int _currentUsage = 0;
  int _maxOpens = 0;
  int _currentOpens = 0;
  bool _loading = true;
  bool _enforceBlocking = true;

  Color _opensColor(int current, int max) {
    if (max <= 0) return Colors.grey;
    final ratio = max > 0 ? (current / max) : 0.0;
    if (ratio < 0.5) return Colors.green;
    if (ratio < 0.8) return Colors.orange;
    return Colors.red;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAppData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _loadCurrentUsage();
    }
  }

  Future<void> _loadAppData() async {
    final prefs = await SharedPreferences.getInstance();
    _enforceBlocking = prefs.getBool('enforce_time_limit_blocking') ?? true;
    final savedLimit = prefs.getInt('app_limit_${widget.packageName}');
    if (savedLimit != null) {
      setState(() {
        _dailyTimeLimit = savedLimit;
      });
    }

    final savedMaxOpens = prefs.getInt('app_max_opens_${widget.packageName}');
    if (savedMaxOpens != null) {
      setState(() {
        _maxOpens = savedMaxOpens;
      });
    }

    await _loadCurrentUsage();
  }

  Future<void> _loadCurrentUsage() async {
    if (!Platform.isAndroid) return;

    try {
      DateTime now = DateTime.now();
      DateTime dayStart = DateTime(now.year, now.month, now.day);
      DateTime dayEnd = dayStart.add(const Duration(days: 1));

      List<UsageInfo> usageInfos =
          await UsageStats.queryUsageStats(dayStart, dayEnd);

      for (var info in usageInfos) {
        if (info.packageName == widget.packageName &&
            info.totalTimeInForeground != null) {
          setState(() {
            _currentUsage =
                (int.tryParse(info.totalTimeInForeground!) ?? 0) ~/ 60000;
          });
          // Sync a minutes counter to SharedPreferences for native fallback
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(
                'flutter.app_min_today_${widget.packageName}', _currentUsage);
          } catch (_) {}
          break;
        }
      }

      // Prefer native opens via MethodChannel for accurate value from FlutterSharedPreferences
      int opensCount = 0;
      try {
        final methodChannel =
            const MethodChannel('com.example.time_tortoise/usage_stats');
        final nativeOpens =
            await methodChannel.invokeMethod<int>('getAppOpens', {
          'packageName': widget.packageName,
        });
        if (nativeOpens != null) opensCount = nativeOpens;
      } catch (_) {}
      if (opensCount == 0) {
        // Fallback to SharedPreferences keys if native not available
        final prefs = await SharedPreferences.getInstance();
        opensCount = prefs.getInt('app_opens_${widget.packageName}') ?? 0;
        if (opensCount == 0) {
          opensCount =
              prefs.getInt('flutter.app_opens_${widget.packageName}') ?? 0;
        }
      }
      setState(() {
        _currentOpens = opensCount;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _saveTimeLimit(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_limit_${widget.packageName}', minutes);
    // Nudge native service to re-evaluate immediately
    try {
      const methodChannel =
          MethodChannel('com.example.time_tortoise/usage_stats');
      await methodChannel.invokeMethod('notifyCheckSchedules');
    } catch (_) {}
  }

  Future<void> _resetTimeLimit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('app_limit_${widget.packageName}');
    try {
      const methodChannel =
          MethodChannel('com.example.time_tortoise/usage_stats');
      await methodChannel.invokeMethod('notifyCheckSchedules');
    } catch (_) {}
  }

  Future<void> _saveMaxOpens(int maxOpens) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_max_opens_${widget.packageName}', maxOpens);
  }

  Future<void> _resetMaxOpens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('app_max_opens_${widget.packageName}');

    // No need to track which apps to monitor - Android service tracks all apps
  }

  String _formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    } else {
      return '${m}m';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appName),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set goals for ${widget.appName}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Here you can set a time limit or max opens for this app.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 32),

                  // App Time Limit Section
                  const Text('App Time Limit',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Current usage: ${_formatMinutes(_currentUsage)}'),
                  if (_dailyTimeLimit > 0) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_dailyTimeLimit > 0)
                          ? ((_currentUsage.toDouble() /
                                      _dailyTimeLimit.toDouble())
                                  .isFinite
                              ? (_currentUsage.toDouble() /
                                      _dailyTimeLimit.toDouble())
                                  .clamp(0.0, 1.0)
                              : 0.0)
                          : 0.0,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _currentUsage > _dailyTimeLimit
                            ? Colors.red
                            : Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  // moved toggle below the Max Opens section
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _showTimeLimitDialog(),
                          child: Text(_dailyTimeLimit > 0
                              ? 'Adjust App Time Limit (${_formatMinutes(_dailyTimeLimit)})'
                              : 'Set App Time Limit'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (_dailyTimeLimit > 0)
                        OutlinedButton(
                          onPressed: () async {
                            await _resetTimeLimit();
                            setState(() {
                              _dailyTimeLimit = 0;
                            });
                            widget.onLimitUpdated?.call();
                          },
                          child: const Text('Remove'),
                        ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Opens Today Section
                  const Text('App Opens Limit',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_maxOpens > 0) ...[
                    LinearProgressIndicator(
                      value: (_maxOpens > 0)
                          ? ((_currentOpens.toDouble() / _maxOpens.toDouble())
                                  .isFinite
                              ? (_currentOpens.toDouble() /
                                      _maxOpens.toDouble())
                                  .clamp(0.0, 1.0)
                              : 0.0)
                          : 0.0,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _opensColor(_currentOpens, _maxOpens),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_currentOpens >= _maxOpens)
                      Row(
                        children: [
                          const Icon(Icons.error_outline,
                              size: 16, color: Colors.red),
                          const SizedBox(width: 6),
                          const Text(
                            'Over limit!',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$_currentOpens/$_maxOpens',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.red),
                          ),
                        ],
                      )
                    else
                      Text(
                        'Max opens per day: $_currentOpens/$_maxOpens',
                        style: TextStyle(
                          fontSize: 12,
                          color: _opensColor(_currentOpens, _maxOpens),
                        ),
                      ),
                  ] else ...[
                    Text('Max opens not set yet',
                        style:
                            TextStyle(fontSize: 14, color: Colors.grey[600])),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _showMaxOpensDialog(),
                          child: Text(_maxOpens > 0
                              ? 'Adjust Max Opens ($_maxOpens)'
                              : 'Set Max Opens'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (_maxOpens > 0)
                        OutlinedButton(
                          onPressed: () async {
                            await _resetMaxOpens();
                            setState(() {
                              _maxOpens = 0;
                            });
                            widget.onLimitUpdated?.call();
                          },
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 24, thickness: 0.8),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Block apps after limit is up'),
                    subtitle: const Text(
                        'Applies to time limits and max opens for this app'),
                    value: _enforceBlocking,
                    onChanged: (val) async {
                      setState(() => _enforceBlocking = val);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('enforce_time_limit_blocking', val);
                      await prefs.setBool(
                          'flutter.enforce_time_limit_blocking', val);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  void _showTimeLimitDialog() {
    int selectedHours = _dailyTimeLimit ~/ 60;
    int selectedMinutes = _dailyTimeLimit % 60;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 300,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Text('Set App Time Limit',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () async {
                      final totalMinutes = selectedHours * 60 + selectedMinutes;
                      await _saveTimeLimit(totalMinutes);
                      setState(() {
                        _dailyTimeLimit = totalMinutes;
                      });
                      widget.onLimitUpdated?.call();
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    // Hours picker
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedHours),
                        itemExtent: 32,
                        onSelectedItemChanged: (value) {
                          selectedHours = value;
                        },
                        children: List.generate(
                            24, (i) => Center(child: Text('$i h'))),
                      ),
                    ),
                    // Minutes picker
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedMinutes ~/ 15),
                        itemExtent: 32,
                        onSelectedItemChanged: (value) {
                          selectedMinutes = value * 15;
                        },
                        children: List.generate(
                            4, (i) => Center(child: Text('${i * 15} m'))),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMaxOpensDialog() {
    int selectedOpens = (_maxOpens > 0) ? _maxOpens : 10;
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 260,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Text('Set Max Opens Per Day',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () async {
                      await _saveMaxOpens(selectedOpens);
                      setState(() {
                        _maxOpens = selectedOpens;
                      });
                      widget.onLimitUpdated?.call();
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: CupertinoPicker(
                  scrollController: FixedExtentScrollController(
                      initialItem: (selectedOpens - 1).clamp(0, 19)),
                  itemExtent: 32,
                  onSelectedItemChanged: (value) {
                    selectedOpens = value + 1; // 1..20
                  },
                  children: List.generate(
                    20,
                    (i) => Center(child: Text('${i + 1} opens')),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
