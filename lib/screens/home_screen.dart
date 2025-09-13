import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:usage_stats/usage_stats.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import 'package:hive/hive.dart';
import '../models/focus_schedule.dart';
import '../l10n/app_localizations.dart';
import '../services/schedule_manager.dart';

class HomeScreen extends StatefulWidget {
  final Function(Map<String, dynamic>?)? onNavigateToSchedule;

  const HomeScreen({super.key, this.onNavigateToSchedule});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  int? _breakEndMs;
  Timer? _breakTimer;
  // State for real app selection in Instant Focus
  List<AppInfo> _installedApps = [];
  bool _loadingApps = false;
  String _focusSearch = '';
  List<String> _focusSelectedApps = [];
  bool? _instantPrefActive; // null until loaded
  // Two-step Break confirmation state on Home active schedule card
  bool _homeBreakConfirm = false;
  // Add blocked apps list
  final List<Map<String, dynamic>> _blockedApps = [
    {
      'name': 'Instagram',
      'icon': Icons.photo_camera,
      'isBlocked': true,
      'blockedUntil': '17:00',
    },
    {
      'name': 'TikTok',
      'icon': Icons.music_note,
      'isBlocked': true,
      'blockedUntil': '17:00',
    },
    {
      'name': 'Twitter',
      'icon': Icons.chat_bubble_outline,
      'isBlocked': false,
      'blockedUntil': null,
    },
  ];

  // Add for Instant Focus
  int _focusDuration = 20; // in minutes
  bool _isFocusActive = false;
  int _focusRemaining = 0;
  Timer? _focusTimer;
  List<String> _focusBlockedApps = [];

  // Add for Active Schedule
  FocusSchedule? _activeSchedule;
  int _activeScheduleRemaining = 0;
  Box<FocusSchedule>? _scheduleBox;
  Timer? _activeScheduleTimer;

  final List<Map<String, dynamic>> _allApps = [
    {'name': 'Instagram', 'icon': Icons.photo_camera},
    {'name': 'TikTok', 'icon': Icons.music_note},
    {'name': 'Twitter', 'icon': Icons.chat_bubble_outline},
    {'name': 'Facebook', 'icon': Icons.facebook},
    {'name': 'YouTube', 'icon': Icons.play_circle},
    {'name': 'Netflix', 'icon': Icons.movie},
    {'name': 'Spotify', 'icon': Icons.music_note},
    {'name': 'WhatsApp', 'icon': Icons.chat},
    {'name': 'Gmail', 'icon': Icons.email},
    {'name': 'Chrome', 'icon': Icons.web},
    {'name': 'Maps', 'icon': Icons.map},
    {'name': 'Camera', 'icon': Icons.camera_alt},
    {'name': 'Snapchat', 'icon': Icons.camera_alt},
    {'name': 'Discord', 'icon': Icons.chat_bubble},
    {'name': 'Reddit', 'icon': Icons.forum},
    {'name': 'LinkedIn', 'icon': Icons.work},
    {'name': 'Pinterest', 'icon': Icons.bookmark},
    {'name': 'Telegram', 'icon': Icons.send},
    {'name': 'Zoom', 'icon': Icons.video_call},
    {'name': 'Teams', 'icon': Icons.groups},
  ];

  List<Map<String, dynamic>> _todayAppUsage = [];
  bool _loadingUsage = false;
  String? _usageError;

  // Add screen time goal data (connected to goals screen)
  Map<String, dynamic> _screenTimeGoal = {
    'title': 'Daily Screen Time',
    'current': 150, // minutes - this would be calculated from actual usage
    'target':
        180, // minutes - from goals screen (will be loaded from SharedPreferences)
    'icon': Icons.phone_android,
  };

  // Calculate total screen time from app usage
  int get _totalScreenTime {
    if (_todayAppUsage.isEmpty) return 0;
    return _todayAppUsage.fold<int>(
        0, (sum, app) => sum + (app['minutes'] as int));
  }

  // Calculate remaining time based on goal
  int get _remainingScreenTime {
    return _screenTimeGoal['target'] - _totalScreenTime;
  }

  // Calculate progress percentage
  double get _screenTimeProgress {
    final target = _screenTimeGoal['target'];
    final targetInt =
        target is int ? target : int.tryParse(target.toString()) ?? 1;
    return (_totalScreenTime.toDouble()) / (targetInt.toDouble());
  }

  // Format time remaining for screen time goal
  String _formatScreenTimeRemaining(int minutes) {
    if (minutes <= 0) return 'Goal exceeded';
    int hours = minutes ~/ 60;
    int remainingMinutes = minutes % 60;
    if (hours > 0) {
      return '${hours}h ${remainingMinutes}m ${AppLocalizations.of(context)!.timeRemaining.toLowerCase()}';
    } else {
      return '${remainingMinutes}m ${AppLocalizations.of(context)!.timeRemaining.toLowerCase()}';
    }
  }

  // Format time remaining for schedule (keep existing function)
  String _formatTimeRemaining(int seconds) {
    if (seconds <= 0) return 'Ended';
    int hours = seconds ~/ 3600;
    int minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m remaining';
    } else {
      return '${minutes}m remaining';
    }
  }

  static const MethodChannel _channel =
      MethodChannel('com.example.time_tortoise/usage_stats');

  Future<void> _requestUsageStatsPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openUsageAccessSettings');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open settings: $e')),
      );
    }
  }

  Future<void> _requestAccessibilityPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open accessibility settings: $e')),
      );
    }
  }

  Future<void> _loadUsageData() async {
    if (!Platform.isAndroid) return;

    setState(() {
      _loadingUsage = true;
      _usageError = null;
    });

    try {
      print('Loading usage data...'); // Debug logging

      // Check if we have permission
      final hasPermission = await UsageStats.checkUsagePermission() ?? false;
      print('Has permission: $hasPermission'); // Debug logging

      if (!hasPermission) {
        print('Permission denied'); // Debug logging
        setState(() {
          _loadingUsage = false;
          _usageError = 'Permission required';
        });
        return;
      }

      // Get today's date range
      final now = DateTime.now();
      final dayStart = DateTime(now.year, now.month, now.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      // Query usage stats
      print('Querying usage stats from $dayStart to $dayEnd'); // Debug logging
      final usageStats = await UsageStats.queryUsageStats(dayStart, dayEnd);
      print('Found ${usageStats.length} usage stats entries'); // Debug logging

      if (usageStats.isEmpty) {
        print('No usage stats found'); // Debug logging
        setState(() {
          _todayAppUsage = [];
          _loadingUsage = false;
        });
        return;
      }

      // Process usage data
      final Map<String, int> appUsage = {};
      final Map<String, String> appNames = {};
      final Map<String, Uint8List?> appIcons = {};

      // Create a map of installed apps for quick lookup
      final Map<String, AppInfo> appInfos = {};
      for (final app in _installedApps) {
        if (app.packageName != null && app.packageName!.isNotEmpty) {
          appInfos[app.packageName!] = app;
        }
      }

      for (final stat in usageStats) {
        final packageName = stat.packageName ?? '';
        if (packageName.isNotEmpty && !_shouldExcludeApp(packageName)) {
          final usageTime = stat.totalTimeInForeground ?? '0';
          final minutes = (int.tryParse(usageTime) ?? 0) ~/
              60000; // Convert milliseconds to minutes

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
                final iconResult = await _channel.invokeMethod(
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

      // Convert to list format for display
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

      // Sort by usage time (descending) and take top apps
      processedUsage.sort((a, b) => b['minutes'].compareTo(a['minutes']));
      final topApps = processedUsage.take(10).toList();

      setState(() {
        _todayAppUsage = topApps;
        _loadingUsage = false;
      });
      print(
          '🏠 Home Screen - Total Screen Time: $_totalScreenTime minutes'); // Debug logging
    } catch (e) {
      print('Usage stats error: $e'); // Debug logging
      setState(() {
        _loadingUsage = false;
        _usageError = e.toString();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedScreenTimeGoal();
    if (Platform.isAndroid) {
      _loadInstalledApps();
    }
    _loadUsageData();
    _scheduleBox = Hive.isBoxOpen('schedules')
        ? Hive.box<FocusSchedule>('schedules')
        : null;
    _checkActiveSchedule();
    _activeScheduleTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) =>
            _checkActiveSchedule()); // Check every 10 seconds for more responsive UI
    _restoreInstantFocusSession();
    _computeInstantPrefActive();
    _loadBreakState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Force check active schedule when app resumes
      _checkActiveSchedule();
      _restoreInstantFocusSession();
      _computeInstantPrefActive();
      _loadBreakState();
    }
  }

  Future<void> _loadBreakState() async {
    final prefs = await SharedPreferences.getInstance();
    final end = prefs.getInt('flutter.break_end_time') ??
        prefs.getInt('break_end_time');
    setState(() {
      _breakEndMs = end;
    });
    _restartBreakTicker();
  }

  void _restartBreakTicker() {
    _breakTimer?.cancel();
    if (_breakEndMs != null &&
        _breakEndMs! > DateTime.now().millisecondsSinceEpoch) {
      _breakTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (_breakEndMs != null &&
            _breakEndMs! <= DateTime.now().millisecondsSinceEpoch) {
          _breakTimer?.cancel();
        }
      });
    }
  }

  String _formatBreakCountdown() {
    final remainingMs =
        (_breakEndMs ?? 0) - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs <= 0) return '0:00';
    final totalSec = (remainingMs / 1000).ceil();
    final m = (totalSec ~/ 60).toString();
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _restoreInstantFocusSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final endMs = prefs.getInt('instant_end_time') ??
          0; // flutter. prefix added by plugin
      final now = DateTime.now().millisecondsSinceEpoch;
      if (endMs > now) {
        final csv = prefs.getString('instant_blocked_apps') ?? '';
        final apps = csv.isEmpty
            ? <String>[]
            : csv
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
        setState(() {
          _isFocusActive = true;
          _focusBlockedApps = apps;
          _focusRemaining = ((endMs - now) ~/ 1000).clamp(0, 24 * 60 * 60);
        });
        // Ensure timer is running
        _focusTimer?.cancel();
        _focusTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) return;
          setState(() {
            if (_focusRemaining > 0) {
              _focusRemaining--;
            } else {
              _isFocusActive = false;
              _focusBlockedApps = [];
              _focusTimer?.cancel();
              // Clear flags when finishing due to restore
              SharedPreferences.getInstance().then((p) async {
                await p.remove('instant_blocked_apps');
                await p.remove('instant_end_time');
                try {
                  await _channel.invokeMethod('notifyCheckSchedules');
                } catch (_) {}
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Focus session complete!')),
              );
            }
          });
        });
        // Nudge service to enforce immediately
        try {
          await _channel.invokeMethod('notifyCheckSchedules');
        } catch (_) {}
        // Ensure header card reflects active state
        if (mounted) setState(() => _instantPrefActive = true);
      } else {
        // No active session
        setState(() {
          _isFocusActive = false;
          _instantPrefActive = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSavedScreenTimeGoal() async {
    final prefs = await SharedPreferences.getInstance();
    final savedGoal = prefs.getInt('daily_screen_time_goal');
    if (savedGoal != null) {
      setState(() {
        _screenTimeGoal['target'] = savedGoal;
      });
    }
  }

  // Public method to refresh screen time goal (called from goals screen)
  Future<void> refreshScreenTimeGoal() async {
    await _loadSavedScreenTimeGoal();
  }

  Future<int> _getStreakDays() async {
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
      return days.clamp(1, 1000000);
    } catch (_) {
      return 1;
    }
  }

  Future<bool> _isInstantFocusActivePref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final endMs = prefs.getInt('instant_end_time') ??
          prefs.getInt('flutter.instant_end_time') ??
          0;
      return endMs > DateTime.now().millisecondsSinceEpoch;
    } catch (_) {
      return false;
    }
  }

  Future<void> _computeInstantPrefActive() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final endMs = prefs.getInt('instant_end_time') ??
          prefs.getInt('flutter.instant_end_time') ??
          0;
      final active = endMs > DateTime.now().millisecondsSinceEpoch;
      if (mounted) setState(() => _instantPrefActive = active);
    } catch (_) {
      if (mounted) setState(() => _instantPrefActive = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _focusTimer?.cancel();
    _activeScheduleTimer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<int?> _pickFocusDuration(
      BuildContext context, int initialMinutes) async {
    final int min = 5;
    final int max = 60;
    int selected = initialMinutes.clamp(min, max);
    final int initialIndex = (selected - min).clamp(0, (max - min));
    return showModalBottomSheet<int>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SizedBox(
          height: 260,
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(_, null),
                      child: const Text('Cancel'),
                    ),
                    const Text('Select duration',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    TextButton(
                      onPressed: () => Navigator.pop(_, selected),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 0),
              Expanded(
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController:
                      FixedExtentScrollController(initialItem: initialIndex),
                  onSelectedItemChanged: (index) {
                    selected = min + index;
                  },
                  children: List.generate((max - min) + 1, (i) {
                    final value = min + i;
                    return Center(child: Text('$value minutes'));
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showInstantFocusSheet() {
    if (_installedApps.isEmpty && Platform.isAndroid) {
      _loadInstalledApps(); // Only reload if not already loaded
    }
    _focusDuration = 20;
    _focusSelectedApps = [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            List<AppInfo> filteredApps = _focusSearch.isEmpty
                ? _installedApps
                : _installedApps
                    .where((app) => app.name
                        .toLowerCase()
                        .contains(_focusSearch.toLowerCase()))
                    .toList();
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.9,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 16,
                  right: 16,
                  top: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.flash_on,
                            color: isDark ? Colors.orange[200] : Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                          'Instant Focus',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : null),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('Focus Duration',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: isDark ? Colors.white : null)),
                    const SizedBox(height: 8),
                    Builder(builder: (context) {
                      final borderColor = isDark
                          ? Colors.orange.withOpacity(0.6)
                          : Colors.orange;
                      final canDec = _focusDuration > 5;
                      final canInc = _focusDuration < 60;
                      final iconColor =
                          isDark ? Colors.orange[200] : Colors.orange;
                      return Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor, width: 1.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: canDec
                                  ? () => setModalState(() => _focusDuration =
                                      (_focusDuration - 5).clamp(5, 60))
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                child: Icon(
                                  Icons.remove,
                                  color: canDec
                                      ? iconColor
                                      : iconColor!.withOpacity(0.3),
                                  size: 22,
                                ),
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 28,
                                color: borderColor.withOpacity(0.7)),
                            InkWell(
                              onTap: () async {
                                final picked = await _pickFocusDuration(
                                    context, _focusDuration);
                                if (picked != null) {
                                  setModalState(() =>
                                      _focusDuration = picked.clamp(5, 60));
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                child: Text(
                                  '$_focusDuration min',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : null,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 28,
                                color: borderColor.withOpacity(0.7)),
                            InkWell(
                              onTap: canInc
                                  ? () => setModalState(() => _focusDuration =
                                      (_focusDuration + 5).clamp(5, 60))
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                child: Icon(
                                  Icons.add,
                                  color: canInc
                                      ? iconColor
                                      : iconColor!.withOpacity(0.3),
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text('Apps to Block',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: isDark ? Colors.white : null)),
                        const Spacer(),
                        Text(
                          '${_focusSelectedApps.length} selected',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search apps...',
                        prefixIcon: Icon(Icons.search,
                            color: isDark ? Colors.white70 : null),
                        border: const OutlineInputBorder(),
                        isDense: true,
                        hintStyle:
                            TextStyle(color: isDark ? Colors.white54 : null),
                      ),
                      style: TextStyle(color: isDark ? Colors.white : null),
                      onChanged: (val) =>
                          setModalState(() => _focusSearch = val),
                    ),
                    const SizedBox(height: 12),
                    _loadingApps
                        ? const Center(child: CircularProgressIndicator())
                        : Expanded(
                            child: GridView.builder(
                              itemCount: filteredApps.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.8,
                              ),
                              itemBuilder: (context, idx) {
                                final app = filteredApps[idx];
                                final isSelected = _focusSelectedApps
                                    .contains(app.packageName);
                                return GestureDetector(
                                  onTap: () => setModalState(() {
                                    if (isSelected) {
                                      _focusSelectedApps
                                          .remove(app.packageName);
                                    } else {
                                      _focusSelectedApps.add(app.packageName);
                                    }
                                  }),
                                  child: Column(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? (isDark
                                                  ? Colors.orange
                                                      .withOpacity(0.15)
                                                  : Colors.orange
                                                      .withOpacity(0.08))
                                              : Colors.grey[200],
                                          border: Border.all(
                                            color: isSelected
                                                ? (isDark
                                                    ? Colors.orange
                                                    : Colors.orange)
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.all(10),
                                        child: app.icon != null
                                            ? Image.memory(app.icon!,
                                                width: 32, height: 32)
                                            : const Icon(Icons.apps, size: 32),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        app.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isSelected
                                              ? (isDark
                                                  ? Colors.orange[300]
                                                  : Colors.orange)
                                              : (isDark
                                                  ? Colors.white
                                                  : Colors.black),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.flash_on),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  isDark ? Colors.deepOrange : Colors.orange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _focusSelectedApps.isEmpty
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    setState(() {
                                      _isFocusActive = true;
                                      _focusBlockedApps =
                                          List.from(_focusSelectedApps);
                                      _focusRemaining = _focusDuration * 60;
                                    });
                                    // Persist Instant Focus session so service can enforce even if app is closed
                                    try {
                                      final prefs =
                                          await SharedPreferences.getInstance();
                                      final endMs = DateTime.now()
                                              .millisecondsSinceEpoch +
                                          (_focusDuration * 60 * 1000);
                                      // Clear any stale session first
                                      await prefs
                                          .remove('instant_blocked_apps');
                                      await prefs.remove('instant_end_time');
                                      await prefs.setString(
                                          'instant_blocked_apps',
                                          _focusBlockedApps.join(','));
                                      await prefs.setInt(
                                          'instant_end_time', endMs);
                                      // Nudge the service to re-evaluate blocks immediately
                                      await _channel
                                          .invokeMethod('notifyCheckSchedules');
                                      await _computeInstantPrefActive();
                                    } catch (_) {}
                                    // Scroll to the bottom to show the timer
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (_scrollController.hasClients) {
                                        _scrollController.animateTo(
                                          _scrollController
                                              .position.maxScrollExtent,
                                          duration:
                                              const Duration(milliseconds: 300),
                                          curve: Curves.easeOut,
                                        );
                                      }
                                    });
                                    _focusTimer?.cancel();
                                    _focusTimer = Timer.periodic(
                                        const Duration(seconds: 1), (timer) {
                                      setState(() {
                                        if (_focusRemaining > 0) {
                                          _focusRemaining--;
                                        } else {
                                          _isFocusActive = false;
                                          _focusBlockedApps = [];
                                          _focusTimer?.cancel();
                                          // Clear Instant Focus flags
                                          SharedPreferences.getInstance()
                                              .then((p) async {
                                            await p
                                                .remove('instant_blocked_apps');
                                            await p.remove('instant_end_time');
                                            try {
                                              await _channel.invokeMethod(
                                                  'notifyCheckSchedules');
                                            } catch (_) {}
                                          });
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                                content: Text(
                                                    'Focus session complete!')),
                                          );
                                        }
                                      });
                                    });
                                  },
                            label: const Text('Start Focus',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _createReadableAppName(String packageName) {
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

  Future<void> _loadInstalledApps() async {
    setState(() {
      _loadingApps = true;
    });
    final apps = await InstalledApps.getInstalledApps(true, true);
    setState(() {
      _installedApps = apps;
      _loadingApps = false;
    });
  }

  Future<void> _sendUnblockToAndroid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('instant_blocked_apps');
      await prefs.remove('instant_end_time');
      // Tell the service to recompute and unblock
      await _channel.invokeMethod('notifyCheckSchedules');
    } catch (_) {}
  }

  void _checkActiveSchedule() {
    if (_scheduleBox == null) return;
    final now = TimeOfDay.now();
    final today = DateTime.now();
    final schedules = _scheduleBox!.values.where((s) => s.isEnabled).toList();

    print(
        '🏠 Home Screen - Checking active schedules at ${now.hour}:${now.minute} on ${_weekdayToShort(today.weekday)}');
    print('🏠 Home Screen - Found ${schedules.length} enabled schedules');

    FocusSchedule? found;
    int remaining = 0;

    for (final schedule in schedules) {
      print('🏠 Home Screen - Checking schedule: ${schedule.name}');
      print('🏠 Home Screen - Schedule days: ${schedule.days}');
      print('🏠 Home Screen - Today: ${_weekdayToShort(today.weekday)}');

      if (schedule.days.contains(_weekdayToShort(today.weekday))) {
        final start =
            TimeOfDay(hour: schedule.startHour, minute: schedule.startMinute);
        final end =
            TimeOfDay(hour: schedule.endHour, minute: schedule.endMinute);

        print(
            '🏠 Home Screen - Schedule time: ${start.hour}:${start.minute} - ${end.hour}:${end.minute}');

        if (_isTimeInRange(now, start, end)) {
          found = schedule;
          remaining = _minutesUntil(end, now) * 60; // seconds
          print('🏠 Home Screen - Found active schedule: ${schedule.name}');
          break;
        }
      }
    }

    setState(() {
      _activeSchedule = found;
      _activeScheduleRemaining = remaining;
    });

    print('🏠 Home Screen - Active schedule: ${found?.name ?? "None"}');

    // Force ScheduleManager to check and update blocking
    ScheduleManager.forceCheckNow();
  }

  bool _isTimeInRange(TimeOfDay now, TimeOfDay start, TimeOfDay end) {
    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    if (startMinutes <= endMinutes) {
      return nowMinutes >= startMinutes && nowMinutes < endMinutes;
    } else {
      // Overnight schedule
      return nowMinutes >= startMinutes || nowMinutes < endMinutes;
    }
  }

  int _minutesUntil(TimeOfDay end, TimeOfDay now) {
    final endMinutes = end.hour * 60 + end.minute;
    final nowMinutes = now.hour * 60 + now.minute;
    int diff = endMinutes - nowMinutes;
    if (diff < 0) diff += 24 * 60;
    return diff;
  }

  String _weekdayToShort(int weekday) {
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return '';
    }
  }

  void _showExtraBlockedAppsDialog(BuildContext context) {
    final allApps = _focusBlockedApps;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Blocked Apps'),
          content: SizedBox(
            width: 300,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: allApps.length,
              itemBuilder: (context, idx) {
                final packageName = allApps[idx];
                final app = _installedApps.firstWhere(
                  (app) => app.packageName == packageName,
                  orElse: () => AppInfo(
                    name: packageName,
                    packageName: packageName,
                    icon: null,
                    versionName: '',
                    versionCode: 0,
                    installedTimestamp: 0,
                    builtWith: BuiltWith.flutter,
                  ),
                );
                return ListTile(
                  leading: app.icon != null
                      ? Image.memory(app.icon!, width: 32, height: 32)
                      : const Icon(Icons.apps),
                  title: Text(app.name),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (Platform.isAndroid) const SizedBox.shrink(),
                const SizedBox.shrink(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)!.todaysUsage,
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                    FutureBuilder<int>(
                      future: _getStreakDays(),
                      builder: (context, snapshot) {
                        final streak = snapshot.data ?? 1;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department,
                                  color: Colors.orange, size: 22),
                              const SizedBox(width: 8),
                              Text('$streak',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange)),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Screen Time Card (now first)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.dailyScreenTime,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_totalScreenTime ~/ 60}h ${_totalScreenTime % 60}m',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                            Text(
                              _formatScreenTimeRemaining(_remainingScreenTime),
                              style: TextStyle(
                                fontSize: 14,
                                color: _remainingScreenTime > 0
                                    ? Colors.green[600]
                                    : Colors.red[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: _screenTimeProgress.clamp(
                              0.0, 1.0), // Ensure value is between 0 and 1
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _screenTimeProgress < 0.5
                                ? Colors.blue
                                : (_screenTimeProgress < 0.8
                                    ? Colors.orange
                                    : Colors.red),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_loadingUsage)
                          const Center(child: CircularProgressIndicator()),
                        if (_usageError != null)
                          Center(
                              child: Text(
                                  AppLocalizations.of(context)!
                                      .errorLoadingUsage,
                                  style: TextStyle(color: Colors.red))),
                        if (!_loadingUsage && _usageError == null)
                          _todayAppUsage.isEmpty
                              ? Center(
                                  child: Text(AppLocalizations.of(context)!
                                      .noUsageDataAvailable))
                              : SizedBox(
                                  height: 60,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _todayAppUsage.length,
                                    separatorBuilder: (context, i) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (context, i) {
                                      final app = _todayAppUsage[i];
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                color: Colors.grey[200],
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              padding: const EdgeInsets.all(8),
                                              child: app['iconBytes'] != null
                                                  ? Image.memory(
                                                      app['iconBytes'],
                                                      width: 20,
                                                      height: 20)
                                                  : Icon(app['icon'],
                                                      color: app['color'],
                                                      size: 20),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${app['minutes']}m',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Instant Focus Card (now after Screen Time)
                ((_instantPrefActive ?? false))
                    ? Card(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF2D1A00)
                            : Colors.orange[100],
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                  AppLocalizations.of(context)!.focusModeActive,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black)),
                              const SizedBox(height: 8),
                              Text(_formatTime(_focusRemaining),
                                  style: const TextStyle(
                                      fontSize: 36,
                                      color: Colors.orange,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ..._focusBlockedApps
                                        .take(5)
                                        .map((packageName) {
                                      final app = _installedApps
                                          .where((app) =>
                                              app.packageName == packageName)
                                          .firstOrNull;
                                      if (app == null)
                                        return const SizedBox.shrink();
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.orange.withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: app.icon != null
                                              ? Image.memory(app.icon!,
                                                  width: 20, height: 20)
                                              : Icon(Icons.apps,
                                                  color: Colors.orange,
                                                  size: 20),
                                        ),
                                      );
                                    }),
                                    if (_focusBlockedApps.length > 5)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: GestureDetector(
                                          onTap: () =>
                                              _showExtraBlockedAppsDialog(
                                                  context),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.orange
                                                  .withOpacity(0.2),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '+${_focusBlockedApps.length - 5}',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.orange,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.stop),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 24),
                                ),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text(
                                          'You really want to give up now?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('No'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Yes'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    setState(() {
                                      _isFocusActive = false;
                                      _focusBlockedApps = [];
                                      _focusTimer?.cancel();
                                      _focusTimer = null;
                                    });
                                    await _sendUnblockToAndroid();
                                    await _computeInstantPrefActive();
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content: Text('Focus ended')));
                                    }
                                  }
                                },
                                label: const Text('End Focus'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Card(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.deepOrange[400]?.withOpacity(0.25)
                            : Colors.orange[50],
                        child: ListTile(
                          leading: Icon(Icons.flash_on,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.orange[200]
                                  : Colors.orange,
                              size: 32),
                          title: Text(
                              AppLocalizations.of(context)!.instantFocus,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : null)),
                          subtitle: Text(
                              AppLocalizations.of(context)!
                                  .instantFocusSubtitle,
                              style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white70
                                      : null)),
                          trailing: Icon(Icons.arrow_forward_ios,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.orange[200]
                                  : Colors.orange),
                          onTap: _showInstantFocusSheet,
                        ),
                      ),
                const SizedBox(height: 20),
                // Active Schedule Card (moved out of Screen Time)
                Card(
                  color: _activeSchedule != null
                      ? (Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF1A237E)
                          : Colors.white)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: _activeSchedule != null
                        ? BorderSide(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.blue
                                    : Colors.blue,
                            width: 2)
                        : BorderSide.none,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: (_activeSchedule != null)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                        .brightness ==
                                                    Brightness.dark
                                                ? Colors.blue[900]
                                                : Colors.blue.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            Icons.schedule,
                                            color:
                                                Theme.of(context).brightness ==
                                                        Brightness.dark
                                                    ? Colors.blue
                                                    : Colors.blue,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppLocalizations.of(context)!
                                                  .activeSchedule,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.white
                                                    : Colors.grey[600],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              _activeSchedule!.name,
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.white
                                                    : null,
                                              ),
                                            ),
                                            Text(
                                              '${_activeSchedule!.startTime.format(context)} - ${_activeSchedule!.endTime.format(context)}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: (_activeSchedule!.blockedApps)
                                      .take(5)
                                      .map((packageName) {
                                    final app = _installedApps.firstWhere(
                                      (a) => a.packageName == packageName,
                                      orElse: () => AppInfo(
                                        name: packageName,
                                        packageName: packageName,
                                        icon: null,
                                        versionName: '',
                                        versionCode: 0,
                                        installedTimestamp: 0,
                                        builtWith: BuiltWith.flutter,
                                      ),
                                    );
                                    return Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.red[100],
                                        borderRadius: BorderRadius.circular(12),
                                        border:
                                            Border.all(color: Colors.red[300]!),
                                      ),
                                      child: app.icon != null
                                          ? Image.memory(app.icon!,
                                              width: 20, height: 20)
                                          : Icon(Icons.apps,
                                              color: Colors.red[600], size: 20),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.blue[800]
                                              : Colors.blue[50],
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color:
                                                Theme.of(context).brightness ==
                                                        Brightness.dark
                                                    ? Colors.blueAccent
                                                    : Colors.blue[200]!,
                                          ),
                                        ),
                                        constraints:
                                            const BoxConstraints(minHeight: 72),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppLocalizations.of(context)!
                                                  .timeRemaining,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.blue[100]
                                                    : Colors.blue[700],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _formatTimeRemaining(
                                                  _activeScheduleRemaining),
                                              style: TextStyle(
                                                fontSize: 15,
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.white
                                                    : Colors.blue[700],
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton.icon(
                                              icon: const Icon(Icons.schedule,
                                                  size: 16),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Colors.blueAccent
                                                        : Colors.blue,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 1),
                                              ),
                                              onPressed: () {
                                                widget.onNavigateToSchedule
                                                    ?.call({
                                                  'title':
                                                      _activeSchedule!.name,
                                                  'startTime': _activeSchedule!
                                                      .startTime
                                                      .format(context),
                                                  'endTime': _activeSchedule!
                                                      .endTime
                                                      .format(context),
                                                  'blockedApps':
                                                      _activeSchedule!
                                                          .blockedApps,
                                                  'isEnabled': _activeSchedule!
                                                      .isEnabled,
                                                });
                                              },
                                              label: Text(
                                                  AppLocalizations.of(context)!
                                                      .viewSchedule,
                                                  style:
                                                      TextStyle(fontSize: 12)),
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          FutureBuilder<bool>(
                                            future: SharedPreferences
                                                    .getInstance()
                                                .then((prefs) =>
                                                    prefs.getBool(
                                                        'schedule_allow_breaks_${_activeSchedule!.id}') ??
                                                    true),
                                            builder: (context, snap) {
                                              final allowBreaks =
                                                  snap.data ?? true;
                                              final breakActive = (_breakEndMs !=
                                                      null &&
                                                  _breakEndMs! >
                                                      DateTime.now()
                                                          .millisecondsSinceEpoch);
                                              if (!allowBreaks || breakActive) {
                                                return const SizedBox.shrink();
                                              }
                                              return SizedBox(
                                                width: double.infinity,
                                                child: TextButton.icon(
                                                  onPressed: () async {
                                                    if (!_homeBreakConfirm) {
                                                      setState(() =>
                                                          _homeBreakConfirm =
                                                              true);
                                                      return;
                                                    }
                                                    int selected = 5;
                                                    final picked =
                                                        await showModalBottomSheet<
                                                            int>(
                                                      context: context,
                                                      builder: (ctx) {
                                                        return SizedBox(
                                                          height: 300,
                                                          child: Column(
                                                            children: [
                                                              const SizedBox(
                                                                  height: 12),
                                                              const Text(
                                                                  'Take a break for...',
                                                                  style: TextStyle(
                                                                      fontSize:
                                                                          16,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600)),
                                                              const SizedBox(
                                                                  height: 8),
                                                              Expanded(
                                                                child:
                                                                    CupertinoPicker(
                                                                  itemExtent:
                                                                      36,
                                                                  scrollController:
                                                                      FixedExtentScrollController(
                                                                          initialItem:
                                                                              4),
                                                                  onSelectedItemChanged:
                                                                      (i) {
                                                                    selected =
                                                                        i + 1;
                                                                  },
                                                                  children: List.generate(
                                                                      15,
                                                                      (i) => Center(
                                                                          child:
                                                                              Text('${i + 1} minutes'))),
                                                                ),
                                                              ),
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(
                                                                        12.0),
                                                                child: SizedBox(
                                                                  width: double
                                                                      .infinity,
                                                                  child:
                                                                      ElevatedButton(
                                                                    onPressed: () =>
                                                                        Navigator.pop(
                                                                            ctx,
                                                                            selected),
                                                                    child: const Text(
                                                                        'Start Break'),
                                                                  ),
                                                                ),
                                                              )
                                                            ],
                                                          ),
                                                        );
                                                      },
                                                    );
                                                    if (picked == null) {
                                                      if (mounted)
                                                        setState(() =>
                                                            _homeBreakConfirm =
                                                                false);
                                                      return;
                                                    }
                                                    final prefs =
                                                        await SharedPreferences
                                                            .getInstance();
                                                    final end = DateTime.now()
                                                            .millisecondsSinceEpoch +
                                                        picked * 60 * 1000;
                                                    await prefs.setInt(
                                                        'break_end_time', end);
                                                    await prefs.setInt(
                                                        'flutter.break_end_time',
                                                        end);
                                                    if (mounted) {
                                                      setState(() {
                                                        _breakEndMs = end;
                                                        _homeBreakConfirm =
                                                            false;
                                                      });
                                                    }
                                                    _restartBreakTicker();
                                                    try {
                                                      const mc = MethodChannel(
                                                          'com.example.time_tortoise/usage_stats');
                                                      await mc.invokeMethod(
                                                          'notifyCheckSchedules');
                                                    } catch (_) {}
                                                  },
                                                  icon: const Icon(
                                                      Icons.pause_circle_filled,
                                                      color: Colors.orange),
                                                  label: _homeBreakConfirm
                                                      ? const Text('Break?',
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.orange,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600))
                                                      : const SizedBox.shrink(),
                                                  style: TextButton.styleFrom(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 12,
                                                        vertical: 8),
                                                    side: BorderSide(
                                                        color: Colors.orange
                                                            .withOpacity(0.8)),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        20)),
                                                    foregroundColor:
                                                        Colors.orange,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ])
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    AppLocalizations.of(context)!
                                        .activeSchedule,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      widget.onNavigateToSchedule?.call(null);
                                    },
                                    icon: const Icon(Icons.schedule),
                                    label: Text(
                                        AppLocalizations.of(context)!.manage),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule_outlined,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[400]
                                        : Colors.grey[400],
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    AppLocalizations.of(context)!
                                        .noActiveSchedule,
                                    style: TextStyle(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white70
                                          : Colors.grey[600],
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_breakEndMs != null &&
                    _breakEndMs! > DateTime.now().millisecondsSinceEpoch)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.orange.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.coffee, color: Colors.orange),
                            const SizedBox(width: 8),
                            Text(
                                'Break in progress • ${_formatBreakCountdown()}',
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        TextButton(
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.remove('break_end_time');
                            await prefs.remove('flutter.break_end_time');
                            setState(() => _breakEndMs = null);
                            _breakTimer?.cancel();
                            try {
                              await _channel
                                  .invokeMethod('notifyCheckSchedules');
                            } catch (_) {}
                          },
                          child: const Text('End Break'),
                        )
                      ],
                    ),
                  ),
                const SizedBox(height: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
