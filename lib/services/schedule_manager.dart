import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/focus_schedule.dart';
import 'package:hive/hive.dart';

class ScheduleManager {
  static const MethodChannel _channel =
      MethodChannel('com.example.time_tortoise/usage_stats');
  static bool _isInitialized = false;
  static List<String> _activeScheduleIds = [];
  static List<String> _blockedApps = [];
  static bool _timerActive = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize SharedPreferences
      await SharedPreferences.getInstance();

      // Load initial state
      await _loadState();

      _isInitialized = true;
      print('ScheduleManager initialized successfully');
    } catch (e) {
      print('Error initializing ScheduleManager: $e');
    }
  }

  static Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load active schedule IDs
      final activeIdsJson = prefs.getString('active_schedule_ids') ?? '[]';
      _activeScheduleIds = List<String>.from(jsonDecode(activeIdsJson));

      // Load blocked apps
      final blockedAppsJson = prefs.getString('blocked_apps') ?? '[]';
      _blockedApps = List<String>.from(jsonDecode(blockedAppsJson));

      // Load timer state
      _timerActive = prefs.getBool('timer_active') ?? false;

      print(
          'ScheduleManager state loaded: active schedules: ${_activeScheduleIds.length}, blocked apps: ${_blockedApps.length}');
    } catch (e) {
      print('Error loading ScheduleManager state: $e');
    }
  }

  static Future<void> forceCheckNow() async {
    try {
      // Check for active schedules and update blocked apps
      await _checkActiveSchedulesAndUpdateBlocking();

      print('ScheduleManager: Force check completed');
    } catch (e) {
      print('Error in force check: $e');
    }
  }

  static Future<void> _checkActiveSchedulesAndUpdateBlocking() async {
    try {
      // Get all schedules from Hive
      final scheduleBox = Hive.isBoxOpen('schedules')
          ? Hive.box<FocusSchedule>('schedules')
          : null;

      if (scheduleBox == null) {
        print('ScheduleManager: No schedule box available');
        return;
      }

      final now = DateTime.now();
      final currentTime = TimeOfDay.now();
      final currentDay = _weekdayToShort(now.weekday);

      print(
          'ScheduleManager: Checking schedules at ${currentTime.hour}:${currentTime.minute} on $currentDay');

      List<String> activeBlockedApps = [];
      List<String> activeScheduleIds = [];

      // Check all enabled schedules
      for (final schedule in scheduleBox.values) {
        if (!schedule.isEnabled) continue;

        print('ScheduleManager: Checking schedule: ${schedule.name}');
        print('ScheduleManager: Schedule days: ${schedule.days}');

        if (schedule.days.contains(currentDay)) {
          final start =
              TimeOfDay(hour: schedule.startHour, minute: schedule.startMinute);
          final end =
              TimeOfDay(hour: schedule.endHour, minute: schedule.endMinute);

          print(
              'ScheduleManager: Schedule time: ${start.hour}:${start.minute} - ${end.hour}:${end.minute}');

          if (_isTimeInRange(currentTime, start, end)) {
            activeScheduleIds.add(schedule.id);
            activeBlockedApps.addAll(schedule.blockedApps);
            print('ScheduleManager: Schedule is ACTIVE: ${schedule.name}');
            print(
                'ScheduleManager: Blocked apps for this schedule: ${schedule.blockedApps}');
          }
        }
      }

      // Remove duplicates
      activeBlockedApps = activeBlockedApps.toSet().toList();

      print('ScheduleManager: Final active schedules: $activeScheduleIds');
      print('ScheduleManager: Final blocked apps: $activeBlockedApps');

      // Persist schedules snapshot for native background enforcement
      await _saveSchedulesSnapshot(scheduleBox);

      // Update the blocked apps
      await updateBlockedApps(activeBlockedApps);
      await updateActiveSchedules(activeScheduleIds);
    } catch (e) {
      print('Error checking active schedules: $e');
    }
  }

  // New method to update blocked apps immediately when schedules are saved
  static Future<void> updateBlockedAppsFromSchedules() async {
    try {
      // Get all schedules from Hive
      final scheduleBox = Hive.isBoxOpen('schedules')
          ? Hive.box<FocusSchedule>('schedules')
          : null;

      if (scheduleBox == null) {
        print(
            'ScheduleManager: No schedule box available for immediate update');
        return;
      }

      final now = DateTime.now();
      final currentTime = TimeOfDay.now();
      final currentDay = _weekdayToShort(now.weekday);

      print(
          'ScheduleManager: Immediate update - checking schedules at ${currentTime.hour}:${currentTime.minute} on $currentDay');

      List<String> activeBlockedApps = [];
      List<String> activeScheduleIds = [];

      // Check all enabled schedules
      for (final schedule in scheduleBox.values) {
        if (!schedule.isEnabled) continue;

        print(
            'ScheduleManager: Immediate update - checking schedule: ${schedule.name}');
        print(
            'ScheduleManager: Immediate update - schedule blocked apps: ${schedule.blockedApps}');

        if (schedule.days.contains(currentDay)) {
          final start =
              TimeOfDay(hour: schedule.startHour, minute: schedule.startMinute);
          final end =
              TimeOfDay(hour: schedule.endHour, minute: schedule.endMinute);

          if (_isTimeInRange(currentTime, start, end)) {
            activeScheduleIds.add(schedule.id);
            activeBlockedApps.addAll(schedule.blockedApps);
            print(
                'ScheduleManager: Immediate update - schedule is ACTIVE: ${schedule.name}');
            print(
                'ScheduleManager: Immediate update - blocked apps: ${schedule.blockedApps}');
          }
        }
      }

      // Remove duplicates
      activeBlockedApps = activeBlockedApps.toSet().toList();

      print(
          'ScheduleManager: Immediate update - final blocked apps: $activeBlockedApps');

      // Persist schedules snapshot for native background enforcement
      await _saveSchedulesSnapshot(scheduleBox);

      // Update the blocked apps immediately
      await updateBlockedApps(activeBlockedApps);
      await updateActiveSchedules(activeScheduleIds);
    } catch (e) {
      print('Error in immediate blocked apps update: $e');
    }
  }

  static bool _isTimeInRange(TimeOfDay now, TimeOfDay start, TimeOfDay end) {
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

  static String _weekdayToShort(int weekday) {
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

  static Map<String, dynamic> getStatus() {
    return {
      'isInitialized': _isInitialized,
      'activeScheduleIds': _activeScheduleIds,
      'blockedApps': _blockedApps,
      'timerActive': _timerActive,
    };
  }

  static Future<void> updateBlockedApps(List<String> blockedApps) async {
    _blockedApps = blockedApps;

    try {
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(blockedApps);
      await prefs.setString('blocked_apps', jsonString);

      print(
          'ScheduleManager: Saving blocked apps to SharedPreferences: $blockedApps');
      print('ScheduleManager: JSON string being saved: $jsonString');

      // Update Android service
      print('ScheduleManager: Calling Android method channel...');
      final result = await _channel.invokeMethod('updateBlockedApps', {
        'blockedApps': blockedApps,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      print('ScheduleManager: Android method channel result: $result');

      print('ScheduleManager: Updated blocked apps: $blockedApps');

      // Verify what was actually saved
      final savedJson = prefs.getString('blocked_apps');
      print('ScheduleManager: Verification - saved JSON: $savedJson');
    } catch (e) {
      print('Error updating blocked apps: $e');
      print('Error details: ${e.toString()}');
      print('Error stack trace: ${StackTrace.current}');
    }
  }

  static Future<void> updateActiveSchedules(List<String> scheduleIds) async {
    _activeScheduleIds = scheduleIds;

    try {
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_schedule_ids', jsonEncode(scheduleIds));

      print('ScheduleManager: Updated active schedules: $scheduleIds');
    } catch (e) {
      print('Error updating active schedules: $e');
    }
  }

  static Future<void> setTimerActive(bool active) async {
    _timerActive = active;

    try {
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('timer_active', active);

      print('ScheduleManager: Timer active: $active');
    } catch (e) {
      print('Error setting timer state: $e');
    }
  }

  static List<String> getActiveScheduleIds() => _activeScheduleIds;
  static List<String> getBlockedApps() => _blockedApps;
  static bool isTimerActive() => _timerActive;
  static bool isInitialized() => _isInitialized;

  // Debug method to test accessibility service
  static Future<void> testAccessibilityService() async {
    try {
      print('ScheduleManager: Testing accessibility service...');
      print('ScheduleManager: Current blocked apps in memory: $_blockedApps');

      // Force update to Android service
      await _channel.invokeMethod('updateBlockedApps', {
        'blockedApps': _blockedApps,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      print(
          'ScheduleManager: Test completed - sent blocked apps to Android service');
    } catch (e) {
      print('Error testing accessibility service: $e');
    }
  }

  // Debug method to clear all blocked apps
  static Future<void> clearAllBlockedApps() async {
    try {
      print('ScheduleManager: Clearing all blocked apps...');

      _blockedApps.clear();

      // Clear from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('blocked_apps');

      // Update Android service with empty list
      await _channel.invokeMethod('updateBlockedApps', {
        'blockedApps': <String>[],
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      print('ScheduleManager: All blocked apps cleared');
    } catch (e) {
      print('Error clearing blocked apps: $e');
    }
  }

  // Debug method to test method channel communication
  static Future<void> testMethodChannel() async {
    try {
      print('ScheduleManager: Testing method channel communication...');

      final result =
          await _channel.invokeMethod('isAccessibilityServiceEnabled');
      print('ScheduleManager: Method channel test result: $result');
    } catch (e) {
      print('Error testing method channel: $e');
    }
  }

  static Future<void> _saveSchedulesSnapshot(
      Box<FocusSchedule> scheduleBox) async {
    try {
      final List<Map<String, dynamic>> snapshot = scheduleBox.values
          .map((s) => {
                'id': s.id,
                'name': s.name,
                'isEnabled': s.isEnabled,
                'startHour': s.startHour,
                'startMinute': s.startMinute,
                'endHour': s.endHour,
                'endMinute': s.endMinute,
                'days': s.days,
                'blockedApps': s.blockedApps,
              })
          .toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('schedules_json', jsonEncode(snapshot));
      await prefs.setInt(
          'schedules_last_updated', DateTime.now().millisecondsSinceEpoch);
      print(
          'ScheduleManager: Saved schedules snapshot (${snapshot.length} items)');
    } catch (e) {
      print('Error saving schedules snapshot: $e');
    }
  }
}
