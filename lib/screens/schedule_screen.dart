import 'dart:async';
import 'package:flutter/material.dart';
import 'add_schedule_screen.dart';
import 'edit_schedule_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/focus_schedule.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import '../services/schedule_manager.dart';
import '../l10n/app_localizations.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/cupertino.dart';

class ScheduleScreen extends StatefulWidget {
  final Map<String, dynamic>? activeSchedule;

  const ScheduleScreen({super.key, this.activeSchedule});

  @override
  _ScheduleScreenState createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late Box<FocusSchedule> _scheduleBox;
  // Retained for potential future use; referenced by _fetchInstalledApps
  List<AppInfo> _installedApps = [];
  bool _loadingApps = false;
  Timer? _uiUpdateTimer;

  // Selection mode variables
  bool _editMode = false;
  Set<String> _selectedScheduleIds = {};
  // Track which schedule card is showing the break confirmation slider
  final Set<String> _breakConfirmIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleBox = Hive.box<FocusSchedule>('schedules');
    _fetchInstalledApps();

    // Ensure ScheduleManager is initialized
    _initializeScheduleManager();

    // Start UI update timer (separate from blocking logic)
    _startUIUpdateTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeScheduleManager() async {
    try {
      await ScheduleManager.initialize();
      print('ScheduleScreen: ScheduleManager initialized');
    } catch (e) {
      print('ScheduleScreen: Error initializing ScheduleManager: $e');
    }
  }

  // Handle app lifecycle changes
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // App came to foreground, force check schedules
      ScheduleManager.forceCheckNow();
      setState(() {}); // Refresh UI
    }
  }

  void _startUIUpdateTimer() {
    _uiUpdateTimer?.cancel();
    // Update UI every 30 seconds to show current schedule status
    _uiUpdateTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {}); // Just refresh the UI display
      }
    });
  }

  Future<void> _fetchInstalledApps() async {
    setState(() {
      _loadingApps = true;
    });
    final apps = await InstalledApps.getInstalledApps(true, true);
    setState(() {
      _installedApps = apps;
      _loadingApps = false;
    });
  }

  // Selection mode methods
  void _toggleEditMode() {
    setState(() {
      _editMode = !_editMode;
      _selectedScheduleIds.clear();
    });
  }

  void _toggleScheduleSelection(String scheduleId) {
    setState(() {
      if (_selectedScheduleIds.contains(scheduleId)) {
        _selectedScheduleIds.remove(scheduleId);
      } else {
        _selectedScheduleIds.add(scheduleId);
      }
    });
  }

  void _deleteSelectedSchedules() async {
    setState(() {
      for (final scheduleId in _selectedScheduleIds) {
        _scheduleBox.delete(scheduleId);
      }
      _selectedScheduleIds.clear();
      _editMode = false;
    });

    // Force ScheduleManager to update after deletion
    await ScheduleManager.forceCheckNow();
  }

  Future<int?> _pickBreakDuration(BuildContext context) async {
    int selected = 5;
    return showModalBottomSheet<int>(
      context: context,
      builder: (ctx) {
        return SizedBox(
          height: 300,
          child: Column(
            children: [
              const SizedBox(height: 12),
              const Text('Take a break for...',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Expanded(
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController: FixedExtentScrollController(initialItem: 4),
                  onSelectedItemChanged: (i) {
                    selected = i + 1;
                  },
                  children: List.generate(
                    15,
                    (i) => Center(child: Text('${i + 1} minutes')),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, selected),
                    child: const Text('Start Break'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _startBreakForMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    final end = DateTime.now().millisecondsSinceEpoch + minutes * 60 * 1000;
    await prefs.setInt('break_end_time', end);
    await prefs.setInt('flutter.break_end_time', end);
    try {
      const mc = MethodChannel('com.example.time_tortoise/usage_stats');
      await mc.invokeMethod('notifyCheckSchedules');
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Break started for ${minutes}m')),
    );
    setState(() {});
  }

  // Updated methods to work with ScheduleManager
  void _addSchedule(FocusSchedule schedule) async {
    await _scheduleBox.put(schedule.id, schedule);

    // Check if the new schedule should be immediately active
    if (_shouldScheduleBeActive(schedule)) {
      print(
          'ScheduleScreen: New schedule should be immediately active: ${schedule.name}');
    }

    // Immediately update blocked apps from all schedules
    await ScheduleManager.updateBlockedAppsFromSchedules();
  }

  void _editSchedule(FocusSchedule schedule) async {
    await _scheduleBox.put(schedule.id, schedule);

    // Check if the edited schedule should be immediately active
    if (_shouldScheduleBeActive(schedule)) {
      print(
          'ScheduleScreen: Edited schedule should be immediately active: ${schedule.name}');
    }

    // Immediately update blocked apps from all schedules
    await ScheduleManager.updateBlockedAppsFromSchedules();
  }

  FocusSchedule? getActiveSchedule() {
    final now = TimeOfDay.now();
    final today = DateTime.now();
    for (final schedule in _scheduleBox.values) {
      if (schedule.isEnabled &&
          schedule.days.contains(_weekdayToShort(today.weekday))) {
        final start =
            TimeOfDay(hour: schedule.startHour, minute: schedule.startMinute);
        final end =
            TimeOfDay(hour: schedule.endHour, minute: schedule.endMinute);
        if (_isTimeInRange(now, start, end)) {
          return schedule;
        }
      }
    }
    return null;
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

  bool _shouldScheduleBeActive(FocusSchedule schedule) {
    final now = TimeOfDay.now();
    final today = DateTime.now();

    if (!schedule.isEnabled) return false;
    if (!schedule.days.contains(_weekdayToShort(today.weekday))) return false;

    final start =
        TimeOfDay(hour: schedule.startHour, minute: schedule.startMinute);
    final end = TimeOfDay(hour: schedule.endHour, minute: schedule.endMinute);

    return _isTimeInRange(now, start, end);
  }

  final List<String> _allDays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat'
  ];

  // Helper method to get display text for days
  String _getDayDisplayText(String day) {
    final dayMap = {
      'Mon': 'M',
      'Tue': 'T',
      'Wed': 'W',
      'Thu': 'Th',
      'Fri': 'F',
      'Sat': 'S',
      'Sun': 'S',
    };
    return dayMap[day] ?? day;
  }

  Future<List<Map<String, dynamic>>> _loadScheduleAppIcons(
      List<String> packageNames) async {
    const MethodChannel channel =
        MethodChannel('com.example.time_tortoise/usage_stats');
    final List<Map<String, dynamic>> results = [];
    for (final pkg in packageNames) {
      try {
        final iconResult =
            await channel.invokeMethod('getAppIconBytes', {'packageName': pkg});
        Uint8List? bytes;
        if (iconResult != null && iconResult is Uint8List) {
          bytes = iconResult;
        } else if (iconResult != null && iconResult is List) {
          bytes = Uint8List.fromList(List<int>.from(iconResult));
        }
        results.add({'packageName': pkg, 'iconBytes': bytes});
      } catch (_) {
        results.add({'packageName': pkg, 'iconBytes': null});
      }
    }
    return results;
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
                AppLocalizations.of(context)!.schedule,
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
                _editMode ? 'Cancel' : 'Manage Schedule',
                style: const TextStyle(color: Colors.blue),
              ),
            ),
          ],
        ),
        actions: [
          // removed debug info button
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (context, snap) {
                if (!snap.hasData) return const SizedBox.shrink();
                final prefs = snap.data!;
                final end = prefs.getInt('flutter.break_end_time') ??
                    prefs.getInt('break_end_time') ??
                    0;
                final now = DateTime.now().millisecondsSinceEpoch;
                if (end <= now) return const SizedBox.shrink();
                String fmtCountdown() {
                  final remaining = end - DateTime.now().millisecondsSinceEpoch;
                  final totalSec = (remaining / 1000).ceil();
                  final m = (totalSec ~/ 60).toString();
                  final s = (totalSec % 60).toString().padLeft(2, '0');
                  return '$m:$s';
                }

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.orange.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        const Icon(Icons.coffee, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text('Break in progress • ${fmtCountdown()}',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                      ]),
                      TextButton(
                        onPressed: () async {
                          await prefs.remove('break_end_time');
                          await prefs.remove('flutter.break_end_time');
                          try {
                            const mc = MethodChannel(
                                'com.example.time_tortoise/usage_stats');
                            await mc.invokeMethod('notifyCheckSchedules');
                          } catch (_) {}
                          if (context.mounted) setState(() {});
                        },
                        child: const Text('End Break'),
                      )
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _scheduleBox.listenable(),
                builder: (context, Box<FocusSchedule> box, _) {
                  final schedules = box.values.toList();
                  if (schedules.isEmpty) {
                    return Center(
                        child:
                            Text(AppLocalizations.of(context)!.noSchedulesYet));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: schedules.length,
                    itemBuilder: (context, idx) {
                      final schedule = schedules[idx];
                      final now = TimeOfDay.now();
                      final today = DateTime.now();
                      final start = TimeOfDay(
                          hour: schedule.startHour,
                          minute: schedule.startMinute);
                      final end = TimeOfDay(
                          hour: schedule.endHour, minute: schedule.endMinute);
                      final isToday = schedule.days
                          .contains(_weekdayToShort(today.weekday));
                      final isActiveNow = schedule.isEnabled &&
                          isToday &&
                          _isTimeInRange(now, start, end);

                      final isSelected = _editMode &&
                          _selectedScheduleIds.contains(schedule.id);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        color: isActiveNow
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF1A237E) // deep blue
                                : Colors.white)
                            : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isActiveNow
                              ? BorderSide(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.blue
                                      : Colors.blue,
                                  width: 2)
                              : BorderSide.none,
                        ),
                        child: InkWell(
                          onTap: _editMode
                              ? () => _toggleScheduleSelection(schedule.id)
                              : null,
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          splashFactory: NoSplash.splashFactory,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.blue.withOpacity(0.12)
                                      : Colors.blue.withOpacity(0.08))
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.blueAccent
                                          : Colors.blue,
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (_editMode)
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        width: _editMode ? 40 : 0,
                                        child: _editMode
                                            ? Checkbox(
                                                value: _selectedScheduleIds
                                                    .contains(schedule.id),
                                                onChanged: (bool? value) {
                                                  _toggleScheduleSelection(
                                                      schedule.id);
                                                },
                                              )
                                            : null,
                                      ),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.blueGrey[800]
                                            : Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.schedule,
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.blue
                                            : Colors.blue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            schedule.name,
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
                                          const SizedBox(height: 4),
                                          Text(
                                            '${schedule.startTime.format(context)} - ${schedule.endTime.format(context)}',
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600]),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Status indicator
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isActiveNow
                                            ? (Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? Colors.green[900]
                                                : Colors.green.withOpacity(0.1))
                                            : (Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? Colors.grey[800]
                                                : Colors.grey.withOpacity(0.1)),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isActiveNow
                                              ? Colors.green
                                              : Colors.grey,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isActiveNow
                                                ? Icons.check_circle
                                                : Icons.schedule,
                                            size: 16,
                                            color: isActiveNow
                                                ? Colors.green
                                                : Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isActiveNow
                                                ? 'Active Now'
                                                : 'Inactive',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: isActiveNow
                                                  ? Colors.green
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                // Days display
                                Row(
                                  children: _allDays.map((day) {
                                    final bool isSelected =
                                        schedule.days.contains(day);
                                    return Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: day == 'Sat' ? 0 : 4,
                                        ),
                                        child: ChoiceChip(
                                          label: Text(
                                            _getDayDisplayText(day),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? Colors.white
                                                  : (Theme.of(context)
                                                              .brightness ==
                                                          Brightness.dark
                                                      ? Colors.white
                                                      : Colors.black),
                                            ),
                                          ),
                                          selected: isSelected,
                                          onSelected: (_) {
                                            // Avoid mutating Hive object during build; schedule update post-frame
                                            final newDays = List<String>.from(
                                                schedule.days);
                                            if (isSelected) {
                                              newDays.remove(day);
                                            } else {
                                              newDays.add(day);
                                            }
                                            final updated = FocusSchedule(
                                              id: schedule.id,
                                              name: schedule.name,
                                              startHour: schedule.startHour,
                                              startMinute: schedule.startMinute,
                                              endHour: schedule.endHour,
                                              endMinute: schedule.endMinute,
                                              blockedApps: List<String>.from(
                                                  schedule.blockedApps),
                                              days: newDays,
                                              isEnabled: schedule.isEnabled,
                                              notificationsEnabled:
                                                  schedule.notificationsEnabled,
                                            );
                                            WidgetsBinding.instance
                                                .addPostFrameCallback((_) {
                                              if (mounted) {
                                                _editSchedule(updated);
                                              }
                                            });
                                            setState(() {});
                                          },
                                          selectedColor:
                                              Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? Colors.blue
                                                  : Colors.blue,
                                          labelStyle: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : (Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.white
                                                    : Colors.black),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          backgroundColor:
                                              Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? const Color(0xFF22272B)
                                                  : Colors.grey[200],
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 6),
                                          showCheckmark: false,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                // Blocked apps display (simplified)
                                if (schedule.blockedApps.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF3B1111)
                                          : Colors.red[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.red[800]!
                                              : Colors.red[200]!),
                                    ),
                                    child: SizedBox(
                                      height: 40,
                                      child: FutureBuilder<
                                          List<Map<String, dynamic>>>(
                                        future: _loadScheduleAppIcons(
                                            schedule.blockedApps),
                                        builder: (context, snapshot) {
                                          final apps = snapshot.data ?? [];
                                          if (apps.isEmpty) {
                                            return Row(
                                              children: [
                                                Icon(Icons.block,
                                                    color: Colors.red[600],
                                                    size: 16),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '${schedule.blockedApps.length} apps blocked',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Colors.white
                                                        : Colors.red[700],
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            );
                                          }
                                          return ListView.separated(
                                            scrollDirection: Axis.horizontal,
                                            itemCount: apps.length,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: 8),
                                            itemBuilder: (_, i) {
                                              final app = apps[i];
                                              return Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    decoration: BoxDecoration(
                                                      color: Theme.of(context)
                                                                  .brightness ==
                                                              Brightness.dark
                                                          ? Colors.red[900]
                                                          : Colors.red[100],
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                    child: app['iconBytes'] !=
                                                            null
                                                        ? Image.memory(
                                                            app['iconBytes'],
                                                            width: 20,
                                                            height: 20)
                                                        : const Icon(Icons.apps,
                                                            size: 20,
                                                            color: Colors.red),
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                // Edit button
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Simple two-step break button (only when schedule is active and breaks allowed, and no break already active)
                                    FutureBuilder<bool>(
                                      future: SharedPreferences.getInstance()
                                          .then((prefs) {
                                        final allow = prefs.getBool(
                                                'schedule_allow_breaks_${schedule.id}') ??
                                            true;
                                        final breakEnd = prefs.getInt(
                                                'flutter.break_end_time') ??
                                            (prefs.getInt('break_end_time') ??
                                                0);
                                        final nowMs = DateTime.now()
                                            .millisecondsSinceEpoch;
                                        final breakActive = breakEnd > nowMs;
                                        return allow &&
                                            isActiveNow &&
                                            !breakActive;
                                      }),
                                      builder: (context, snap) {
                                        final show = snap.data ?? false;
                                        if (!show)
                                          return const SizedBox.shrink();
                                        return TextButton.icon(
                                          onPressed: () async {
                                            final id = schedule.id;
                                            if (!_breakConfirmIds
                                                .contains(id)) {
                                              setState(() =>
                                                  _breakConfirmIds.add(id));
                                              return;
                                            }
                                            final picked =
                                                await _pickBreakDuration(
                                                    context);
                                            if (picked != null) {
                                              await _startBreakForMinutes(
                                                  picked);
                                            }
                                            if (mounted) {
                                              setState(() =>
                                                  _breakConfirmIds.remove(id));
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.pause_circle_filled,
                                            color: Colors.orange,
                                          ),
                                          label: _breakConfirmIds
                                                  .contains(schedule.id)
                                              ? const Text(
                                                  'Break?',
                                                  style: TextStyle(
                                                      color: Colors.orange,
                                                      fontWeight:
                                                          FontWeight.w600),
                                                )
                                              : const SizedBox.shrink(),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                            side: BorderSide(
                                                color: Colors.orange
                                                    .withOpacity(0.8)),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            foregroundColor: Colors.orange,
                                          ),
                                        );
                                      },
                                    ),
                                    TextButton.icon(
                                      onPressed: () async {
                                        final result = await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                EditScheduleScreen(
                                                    schedule: schedule),
                                          ),
                                        );

                                        if (result != null &&
                                            result is FocusSchedule) {
                                          _editSchedule(result);

                                          // Show feedback if schedule should be immediately active
                                          if (_shouldScheduleBeActive(result)) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Schedule "${result.name}" is now active!'),
                                                backgroundColor: Colors.green,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(Icons.edit),
                                      label: const Text('Edit'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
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
                        onPressed: _selectedScheduleIds.isNotEmpty
                            ? _deleteSelectedSchedules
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
          ? const SizedBox.shrink()
          : FloatingActionButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddScheduleScreen(),
                  ),
                );

                if (result != null && result is FocusSchedule) {
                  _addSchedule(result);

                  // Show feedback if schedule should be immediately active
                  if (_shouldScheduleBeActive(result)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Schedule "${result.name}" is now active!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              child: const Icon(Icons.add),
            ),
    );
  }
}

class _BreakSlider extends StatelessWidget {
  final bool isConfirming;
  final VoidCallback onToggle;
  final VoidCallback onConfirm;

  const _BreakSlider({
    required this.isConfirming,
    required this.onToggle,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      height: 38,
      constraints: const BoxConstraints(minWidth: 56),
      decoration: BoxDecoration(
        color: isConfirming
            ? (isDark ? Colors.orange.withOpacity(0.15) : Colors.orange[50])
            : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isConfirming
              ? (isDark ? Colors.orangeAccent : Colors.orange)
              : (isDark ? Colors.orange.withOpacity(0.4) : Colors.orange),
          width: isConfirming ? 1.5 : 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            left: isConfirming ? 8 : 6,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onToggle,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark ? Colors.orange : Colors.orange,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.pause, size: 16, color: Colors.white),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            left: isConfirming ? 44 : 40,
            child: GestureDetector(
              onTap: isConfirming ? onConfirm : onToggle,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: isConfirming ? 1 : 0,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6, right: 10),
                  child: Text(
                    'Break?',
                    style: TextStyle(
                      color: isDark ? Colors.orange[200] : Colors.orange[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
