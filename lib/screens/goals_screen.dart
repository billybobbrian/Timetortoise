import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
// unused import removed
import 'package:usage_stats/usage_stats.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'goal_details_screen.dart';
import 'custom_goal_details_screen.dart';
import '../l10n/app_localizations.dart';

class GoalsScreen extends StatefulWidget {
  final VoidCallback? onGoalUpdated;

  const GoalsScreen({super.key, this.onGoalUpdated});

  @override
  _GoalsScreenState createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> with WidgetsBindingObserver {
  final List<Map<String, dynamic>> _goals = [
    {
      'title': 'Daily Screen Time',
      'current': 0, // will be set to real average
      'target': 180, // minutes
      'icon': Icons.phone_android,
    },
  ];

  Color _goalProgressColor(double progress) {
    if (!(progress.isFinite)) return Colors.grey;
    if (progress < 0.5) return Colors.green;
    if (progress < 0.8) return Colors.orange;
    return Colors.red;
  }

  // Real installed apps list
  List<Map<String, dynamic>> _allApps = [];
  bool _loadingApps = false;

  bool _editMode = false;
  Set<int> _selectedGoalIndexes = {};
  bool _loadingUsage = false;
  String? _usageError;

  // Predefined app categories for quick goal creation (unused)
  /* final Map<String, List<String>> _appCategories = {
    'Social Media': [
      'com.instagram.android',
      'com.facebook.katana',
      'com.facebook.orca',
      'com.tiktok.lite',
      'com.twitter.android',
      'com.snapchat.android',
      'com.whatsapp',
      'com.telegram.messenger',
      'com.discord',
      'com.reddit.frontpage',
      'com.pinterest',
      'com.linkedin.android',
      'com.google.android.apps.messaging',
      'com.skype.raider',
      'com.viber.voip',
    ],
    'Gaming': [
      'com.roblox.client',
      'com.epicgames.fortnite',
      'com.activision.callofduty.shooter',
      'com.tencent.ig',
      'com.gametion.crowd',
      'com.supercell.clashofclans',
      'com.supercell.clashroyale',
      'com.supercell.brawlstars',
      'com.nianticlabs.pokemongo',
      'com.mojang.minecraftpe',
      'com.ea.gp.fifamobile',
      'com.king.candycrushsaga',
      'com.king.candycrushsoda',
      'com.king.farmheroes',
      'com.king.bubblewitch3',
    ],
    'Entertainment': [
      'com.netflix.mediaclient',
      'com.amazon.avod.thirdpartyclient',
      'com.disney.disneyplus',
      'com.hbo.hbonow',
      'com.spotify.music',
      'com.google.android.youtube',
      'com.google.android.apps.youtube.music',
      'com.apple.android.music',
      'com.soundcloud.android',
      'com.pandora.android',
      'com.plexapp.android',
      'com.vudu.airwatch',
      'com.crunchyroll.anime',
      'com.funimation.anime',
      'com.hulu.plus',
    ],
    'Productivity': [
      'com.microsoft.office.word',
      'com.microsoft.office.excel',
      'com.microsoft.office.powerpoint',
      'com.google.android.apps.docs.editors.docs',
      'com.google.android.apps.docs.editors.sheets',
      'com.google.android.apps.docs.editors.slides',
      'com.dropbox.android',
      'com.google.android.apps.drive',
      'com.microsoft.skydrive',
      'com.evernote',
      'com.trello',
      'com.asana',
      'com.slack',
      'com.microsoft.teams',
      'com.zoom.us',
    ],
    'Shopping': [
      'com.amazon.mShop.android.shopping',
      'com.ebay.mobile',
      'com.walmart.android',
      'com.target.supertarget',
      'com.bestbuy.android',
      'com.etsy.android',
      'com.alibaba.aliexpresshd',
      'com.wish',
      'com.shopify.shopify',
      'com.wayfair.wayfair',
      'com.overstock.android',
      'com.homedepot.android',
      'com.lowes.android',
      'com.ikea.android',
      'com.target.supertarget',
    ],
  }; */

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedGoals();
    _loadCustomGoals(); // Load custom goals from storage
    _fetchDailyAverageScreenTime();
    _loadInstalledApps();
  }

  Future<void> _cleanupAppLimits(List<String> packageNames) async {
    final prefs = await SharedPreferences.getInstance();
    for (final pkg in packageNames) {
      if (pkg.isEmpty) continue;
      await prefs.remove('app_limit_$pkg');
      await prefs.remove('flutter.app_limit_$pkg');
      await prefs.remove('app_max_opens_$pkg');
      await prefs.remove('flutter.app_max_opens_$pkg');
      // Optional: clear daily counters so UI reflects reset immediately
      await prefs.remove('flutter.app_opens_$pkg');
      await prefs.remove('flutter.app_ms_today_$pkg');
    }
    try {
      await const MethodChannel('com.example.time_tortoise/usage_stats')
          .invokeMethod('notifyCheckSchedules');
    } catch (_) {}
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
      // Refresh usage data when app is resumed
      _fetchDailyAverageScreenTime();
    }
  }

  Future<void> _loadSavedGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDailyGoal = prefs.getInt('daily_screen_time_goal');
    if (savedDailyGoal != null) {
      setState(() {
        _goals[0]['target'] = savedDailyGoal;
      });
    }
  }

  Future<void> _saveDailyScreenTimeGoal(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_screen_time_goal', minutes);
    setState(() {
      _goals[0]['target'] = minutes;
    });
  }

  Future<void> _loadCustomGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final customGoalsJson = prefs.getStringList('custom_goals') ?? [];

    for (String goalJson in customGoalsJson) {
      try {
        // Parse the goal data (simple format: title|target|apps|packageNames)
        final parts = goalJson.split('|');
        if (parts.length >= 4) {
          final title = parts[0];
          final target = int.tryParse(parts[1]) ?? 0;
          final apps = parts[2].split(',');
          final packageNames = parts[3].split(',');

          // Only add if it's not the daily screen time goal
          if (title != 'Daily Screen Time') {
            setState(() {
              _goals.add({
                'title': title,
                'current': 0,
                'target': target,
                'icon': Icons.flag, // Default icon for custom goals
                'apps': apps,
                'packageNames': packageNames,
              });
            });
          }
        }
      } catch (e) {
        print('Error loading custom goal: $e');
      }
    }
  }

  Future<void> _saveCustomGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final customGoals =
        _goals.where((goal) => goal['title'] != 'Daily Screen Time').toList();

    final customGoalsJson = customGoals.map((goal) {
      final apps = (goal['apps'] as List<dynamic>?)?.join(',') ?? '';
      final packageNames =
          (goal['packageNames'] as List<dynamic>?)?.join(',') ?? '';
      return '${goal['title']}|${goal['target']}|$apps|$packageNames';
    }).toList();

    await prefs.setStringList('custom_goals', customGoalsJson);
    print('Saved ${customGoalsJson.length} custom goals to storage');
  }

  Future<void> _deleteCustomGoal(int index) async {
    if (index > 0 && index < _goals.length) {
      // Don't delete the daily screen time goal
      // Clean up per-app limits tied to this goal
      final goal = _goals[index];
      final pkgs = (goal['packageNames'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          [];
      await _cleanupAppLimits(pkgs);
      setState(() {
        _goals.removeAt(index);
      });
      await _saveCustomGoals();
    }
  }

  Future<void> _fetchDailyAverageScreenTime() async {
    if (!Platform.isAndroid) return;
    setState(() {
      _loadingUsage = true;
      _usageError = null;
    });
    try {
      // Get today's usage instead of 7-day average
      DateTime now = DateTime.now();
      DateTime dayStart = DateTime(now.year, now.month, now.day);
      DateTime dayEnd = dayStart.add(const Duration(days: 1));

      List<UsageInfo> usageInfos =
          await UsageStats.queryUsageStats(dayStart, dayEnd);
      int totalMinutes = 0;

      // Use the same logic as custom goals - filter out system apps
      for (final stat in usageInfos) {
        final packageName = stat.packageName ?? '';
        if (packageName.isNotEmpty && !_shouldExcludeApp(packageName)) {
          final usageTime = stat.totalTimeInForeground ?? '0';
          final minutes = (int.tryParse(usageTime) ?? 0) ~/ 60000;
          if (minutes > 0) {
            totalMinutes += minutes;
          }
        }
      }

      setState(() {
        _goals[0]['current'] = totalMinutes;
        _loadingUsage = false;
      });

      print('🎯 Goals Screen - Daily Screen Time: $totalMinutes minutes');

      // Also update custom goals usage
      await _updateCustomGoalsUsage(usageInfos);
    } catch (e) {
      setState(() {
        _usageError = e.toString();
        _loadingUsage = false;
      });
    }
  }

  Future<void> _updateCustomGoalsUsage(List<UsageInfo> usageInfos) async {
    if (!Platform.isAndroid) return;

    try {
      // Use the exact same logic as the custom goal details screen
      // Create a map of package names to usage time
      final Map<String, int> appUsage = {};

      for (final stat in usageInfos) {
        final packageName = stat.packageName ?? '';
        if (packageName.isNotEmpty && !_shouldExcludeApp(packageName)) {
          final usageTime = stat.totalTimeInForeground ?? '0';
          final minutes = (int.tryParse(usageTime) ?? 0) ~/ 60000;
          if (minutes > 0) {
            appUsage[packageName] = (appUsage[packageName] ?? 0) + minutes;
          }
        }
      }

      // Update each custom goal's current usage using the same logic
      for (int i = 1; i < _goals.length; i++) {
        final goal = _goals[i];
        final packageNames = goal['packageNames'] as List<dynamic>?;

        if (packageNames != null) {
          int totalUsage = 0;
          print('🔍 Updating goal: ${goal['title']}');
          print('🔍 Package names: $packageNames');

          for (String packageName in packageNames) {
            int usage = appUsage[packageName] ?? 0;
            totalUsage += usage;
            print('🔍 $packageName: ${usage} minutes');
          }

          print('🔍 Total usage for ${goal['title']}: $totalUsage minutes');

          setState(() {
            _goals[i]['current'] = totalUsage;
          });
        }
      }
    } catch (e) {
      print('Error updating custom goals usage: $e');
    }
  }

  Future<void> _loadInstalledApps() async {
    if (!Platform.isAndroid) return;

    setState(() {
      _loadingApps = true;
    });

    try {
      final apps = await InstalledApps.getInstalledApps(true, true);

      // Create a map for quick lookup of app info
      final Map<String, AppInfo> appInfoMap = {};
      for (AppInfo app in apps) {
        if (app.packageName != null && app.packageName!.isNotEmpty) {
          appInfoMap[app.packageName!] = app;
        }
      }

      // Filter and format apps for display
      final List<Map<String, dynamic>> formattedApps = [];

      for (AppInfo app in apps) {
        if (app.packageName != null &&
            app.packageName!.isNotEmpty &&
            app.name != null &&
            app.name!.isNotEmpty &&
            !_shouldExcludeApp(app.packageName!)) {
          // Get app icon
          Uint8List? iconBytes;
          try {
            final iconResult = await const MethodChannel(
                    'com.example.time_tortoise/usage_stats')
                .invokeMethod(
                    'getAppIconBytes', {'packageName': app.packageName!});
            if (iconResult != null && iconResult is Uint8List) {
              iconBytes = iconResult;
            } else if (iconResult != null && iconResult is List) {
              iconBytes = Uint8List.fromList(List<int>.from(iconResult));
            }
          } catch (_) {}

          formattedApps.add({
            'name': app.name!,
            'packageName': app.packageName!,
            'iconBytes': iconBytes,
            'icon': Icons.apps, // Fallback icon
          });
        }
      }

      // Sort alphabetically by name
      formattedApps.sort((a, b) => a['name'].compareTo(b['name']));

      setState(() {
        _allApps = formattedApps;
        _loadingApps = false;
      });
    } catch (e) {
      print('Error loading installed apps: $e');
      setState(() {
        _loadingApps = false;
      });
    }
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

  void _toggleEditMode() {
    setState(() {
      _editMode = !_editMode;
      _selectedGoalIndexes.clear();
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedGoalIndexes.length == _goals.length) {
        _selectedGoalIndexes.clear();
      } else {
        _selectedGoalIndexes = Set.from(List.generate(_goals.length, (i) => i));
      }
    });
  }

  void _toggleGoalSelection(int index) {
    setState(() {
      if (_selectedGoalIndexes.contains(index)) {
        _selectedGoalIndexes.remove(index);
      } else {
        _selectedGoalIndexes.add(index);
      }
    });
  }

  void _deleteSelectedGoals() async {
    // Collect package names from selected goals (skip index 0)
    final Set<String> pkgsToClean = {};
    final sortedIndexes = _selectedGoalIndexes.toList()
      ..sort((a, b) => b.compareTo(a));
    for (final i in sortedIndexes) {
      if (i <= 0 || i >= _goals.length) continue;
      final goal = _goals[i];
      final pkgs = (goal['packageNames'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          [];
      pkgsToClean.addAll(pkgs);
    }

    setState(() {
      for (final i in sortedIndexes) {
        _goals.removeAt(i);
      }
      _selectedGoalIndexes.clear();
      _editMode = false;
    });
    // Save the updated goals list to persistent storage
    await _saveCustomGoals();
    // Cleanup associated per-app limits and counters
    await _cleanupAppLimits(pkgsToClean.toList());
  }

  void _showAddGoalDialog() async {
    String goalName = '';
    Set<int> selectedAppIndexes = {};
    int timeLimitMinutes = 60; // Default to 1 hour
    bool nameError = false;
    String appSearchQuery = '';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 24,
          ),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              // Helper method to format time display
              String formatTime(int minutes) {
                int hours = minutes ~/ 60;
                int mins = minutes % 60;
                if (hours > 0) {
                  return '${hours}h ${mins}m';
                } else {
                  return '${mins}m';
                }
              }

              // Filter apps by search query (by name, case-insensitive)
              final List<Map<String, dynamic>> visibleApps =
                  appSearchQuery.trim().isEmpty
                      ? _allApps
                      : _allApps.where((app) {
                          final name = (app['name'] ?? '').toString();
                          return name
                              .toLowerCase()
                              .contains(appSearchQuery.toLowerCase());
                        }).toList();

              return Container(
                height: MediaQuery.of(context).size.height *
                    0.9, // 90% of screen height
                child: Column(
                  children: [
                    // Fixed content - no scrolling
                    const Text('Create a Custom Goal',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'Goal Name',
                        border: const OutlineInputBorder(),
                        errorText: nameError ? 'create a goal name' : null,
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          goalName = val;
                          if (nameError && goalName.trim().isNotEmpty) {
                            nameError = false;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Suggestions: Social Media, Gaming, Entertainment, Shopping, News & Reading, Dating',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Set Time Limit',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        title: Text(formatTime(timeLimitMinutes)),
                        subtitle: const Text('Tap to change'),
                        trailing: const Icon(Icons.access_time),
                        onTap: () {
                          // Show native-style time picker using CupertinoPicker
                          showModalBottomSheet(
                            context: context,
                            builder: (context) {
                              int tempHours = timeLimitMinutes ~/ 60;
                              int tempMinutes = timeLimitMinutes % 60;

                              return Container(
                                height: 300,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const Text('Cancel'),
                                        ),
                                        const Text('Set Time Limit',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold)),
                                        TextButton(
                                          onPressed: () {
                                            setModalState(() {
                                              timeLimitMinutes =
                                                  tempHours * 60 + tempMinutes;
                                            });
                                            Navigator.pop(context);
                                          },
                                          child: const Text('Done'),
                                        ),
                                      ],
                                    ),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: CupertinoPicker(
                                              itemExtent: 32,
                                              onSelectedItemChanged: (index) {
                                                tempHours = index;
                                              },
                                              children: List.generate(
                                                  24,
                                                  (index) => Center(
                                                      child: Text('$index h'))),
                                              scrollController:
                                                  FixedExtentScrollController(
                                                initialItem: tempHours,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: CupertinoPicker(
                                              itemExtent: 32,
                                              onSelectedItemChanged: (index) {
                                                tempMinutes = index *
                                                    5; // 5-minute increments
                                              },
                                              children: List.generate(
                                                  12,
                                                  (index) => Center(
                                                      child: Text(
                                                          '${index * 5} m'))),
                                              scrollController:
                                                  FixedExtentScrollController(
                                                initialItem: tempMinutes ~/ 5,
                                              ),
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
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Text('Select Apps',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text(
                          '${selectedAppIndexes.length} selected',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),
                    // Search field for apps
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search apps',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      onChanged: (q) {
                        setModalState(() {
                          appSearchQuery = q;
                        });
                      },
                    ),

                    const SizedBox(height: 8),
                    // Only the app selection grid is scrollable
                    Expanded(
                      child: _loadingApps
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(),
                              ),
                            )
                          : visibleApps.isEmpty
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text('No apps found'),
                                  ),
                                )
                              : GridView.builder(
                                  itemCount: visibleApps.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                    childAspectRatio: 0.8,
                                  ),
                                  itemBuilder: (context, idx) {
                                    final app = visibleApps[idx];
                                    // Map back to original index to keep selection stable
                                    final originalIndex = _allApps.indexOf(app);
                                    final isSelected = selectedAppIndexes
                                        .contains(originalIndex);
                                    return GestureDetector(
                                      onTap: () {
                                        setModalState(() {
                                          if (isSelected) {
                                            selectedAppIndexes
                                                .remove(originalIndex);
                                          } else {
                                            selectedAppIndexes
                                                .add(originalIndex);
                                          }
                                        });
                                      },
                                      child: Column(
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? const Color(
                                                      0xFF22C55E) // green-500
                                                  : Colors.grey[200],
                                              border: Border.all(
                                                color: isSelected
                                                    ? const Color(
                                                        0xFF16A34A) // green-600
                                                    : Colors.transparent,
                                                width: 2,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.all(10),
                                            child: app['iconBytes'] != null
                                                ? Image.memory(
                                                    app['iconBytes']!,
                                                    width: 32,
                                                    height: 32)
                                                : Icon(app['icon'], size: 32),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(app['name'],
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: isSelected
                                                      ? const Color(0xFF16A34A)
                                                      : (Theme.of(context)
                                                                  .brightness ==
                                                              Brightness.dark
                                                          ? Colors.white
                                                          : Colors.black))),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                    ),
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'You can adjust time limits for each app after creating this goal',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            side: BorderSide(color: Colors.grey.shade300),
                            elevation: 1,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            if (goalName.trim().isEmpty) {
                              setModalState(() {
                                nameError = true;
                              });
                              return;
                            }
                            if (selectedAppIndexes.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Please select at least one app.'),
                                ),
                              );
                              return;
                            }
                            setState(() {
                              _goals.add({
                                'title': goalName,
                                'current': 0,
                                'target': timeLimitMinutes,
                                'icon': _allApps[selectedAppIndexes.first]
                                    ['icon'],
                                'apps': selectedAppIndexes
                                    .map((i) => _allApps[i]['name'])
                                    .toList(),
                                'packageNames': selectedAppIndexes
                                    .map((i) => _allApps[i]['packageName'])
                                    .toList(),
                              });
                            });
                            // Save custom goals to storage
                            await _saveCustomGoals();
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                          child: const Text('Add Goal'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showTimePicker(int index) async {
    int initialMinutes = _goals[index]['target'];
    int initialHours = initialMinutes ~/ 60;
    int initialMins = initialMinutes % 60;
    int selectedHour = initialHours;
    int selectedMin = initialMins;

    await showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 250,
          color: Colors.black,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: CupertinoPicker(
                        backgroundColor: Colors.black,
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedHour),
                        itemExtent: 40,
                        onSelectedItemChanged: (value) {
                          selectedHour = value;
                        },
                        children: List.generate(
                            24,
                            (i) => Center(
                                  child: Text('$i hours',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold)),
                                )),
                      ),
                    ),
                    Expanded(
                      child: CupertinoPicker(
                        backgroundColor: Colors.black,
                        scrollController: FixedExtentScrollController(
                            initialItem: selectedMin),
                        itemExtent: 40,
                        onSelectedItemChanged: (value) {
                          selectedMin = value;
                        },
                        children: List.generate(
                            60,
                            (i) => Center(
                                  child: Text('$i min',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold)),
                                )),
                      ),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                color: Colors.blue,
                child: const Text('Set Goal'),
                onPressed: () {
                  setState(() {
                    _goals[index]['target'] = selectedHour * 60 + selectedMin;
                  });
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _goToGoalDetails(BuildContext context, Map<String, dynamic> goal) {
    print('Navigating to GoalDetailsScreen for goal: ${goal['title']}');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => goal['title'] == 'Daily Screen Time'
            ? GoalDetailsScreen(
                goal: goal,
                onGoalUpdated: () {
                  // Refresh goals when returning from details screen
                  _loadSavedGoals();
                  _saveCustomGoals(); // Save custom goals after update
                  // Notify parent (main screen) that goal was updated
                  widget.onGoalUpdated?.call();
                },
              )
            : CustomGoalDetailsScreen(
                goal: goal,
                onGoalUpdated: () {
                  // Refresh goals when returning from details screen
                  _loadSavedGoals();
                  _saveCustomGoals(); // Save custom goals after update
                  _fetchDailyAverageScreenTime(); // Update usage data
                  // Notify parent (main screen) that goal was updated
                  widget.onGoalUpdated?.call();
                },
              ),
      ),
    ).then((_) {
      // When returning from goal details, refresh the goals and usage data
      _loadSavedGoals();
      _fetchDailyAverageScreenTime(); // Refresh usage data when returning
      // Don't reload custom goals here as they're already in memory
      // _loadCustomGoals(); // This was causing duplicates

      // Notify parent to refresh home screen as well
      widget.onGoalUpdated?.call();
    });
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 0),
              child: Text(
                AppLocalizations.of(context)!.goals,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
            TextButton(
              onPressed: _toggleEditMode,
              child: Text(
                _editMode ? 'Cancel' : 'Edit',
                style: const TextStyle(color: Colors.blue),
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _fetchDailyAverageScreenTime();
        },
        child: ListView(
          children: [
            const SizedBox(height: 16),
            ...List.generate(_goals.length, (i) {
              final goal = _goals[i];
              final num currentVal =
                  (goal['current'] is num) ? goal['current'] as num : 0;
              final num targetVal =
                  (goal['target'] is num) ? goal['target'] as num : 0;
              final double rawProgress = (targetVal > 0)
                  ? (currentVal.toDouble() / targetVal.toDouble())
                  : 0.0;
              final double progress =
                  (rawProgress.isFinite && !rawProgress.isNaN)
                      ? rawProgress.clamp(0.0, 1.0)
                      : 0.0;
              final int percent = ((progress * 100)).round().clamp(0, 100);
              final progressColor = _goalProgressColor(progress);
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: InkWell(
                  onTap: _editMode
                      ? () => _toggleGoalSelection(i)
                      : () {
                          print('Tapped goal card: ${goal['title']}');
                          _goToGoalDetails(context, goal);
                        },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: _editMode ? 40 : 0,
                              child: _editMode
                                  ? Checkbox(
                                      value: _selectedGoalIndexes.contains(i),
                                      onChanged: (bool? value) {
                                        _toggleGoalSelection(i);
                                      },
                                    )
                                  : null,
                            ),
                            Icon(goal['icon'], size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    goal['title'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  i == 0 && _loadingUsage
                                      ? const Text('Loading...',
                                          style: TextStyle(
                                              color: Colors.grey, fontSize: 14))
                                      : i == 0 && _usageError != null
                                          ? Text('Error: $_usageError',
                                              style: const TextStyle(
                                                  color: Colors.red,
                                                  fontSize: 14))
                                          : Text(
                                              '${_formatMinutes(goal['current'])} / ${_formatMinutes(goal['target'])}',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                ],
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: !_editMode
                                  ? const Icon(Icons.arrow_forward_ios,
                                      color: Colors.grey,
                                      key: ValueKey('arrow'))
                                  : const SizedBox.shrink(
                                      key: ValueKey('no_arrow')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.grey[200],
                            valueColor:
                                AlwaysStoppedAnimation<Color>(progressColor),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$percent% of daily goal',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: _editMode
          ? SafeArea(
              minimum: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Theme.of(context).colorScheme.surface
                      : Colors.white,
                  boxShadow: Theme.of(context).brightness == Brightness.dark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, -2),
                          ),
                        ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _selectedGoalIndexes.isNotEmpty
                            ? _deleteSelectedGoals
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButton: _editMode
          ? null
          : FloatingActionButton(
              onPressed: _showAddGoalDialog,
              child: const Icon(Icons.add),
            ),
    );
  }
}
