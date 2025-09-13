import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'focus_schedule.g.dart';

@HiveType(typeId: 0)
class FocusSchedule extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int startHour;

  @HiveField(3)
  int startMinute;

  @HiveField(4)
  int endHour;

  @HiveField(5)
  int endMinute;

  @HiveField(6)
  List<String> blockedApps;

  @HiveField(7)
  List<String> days;

  @HiveField(8)
  bool isEnabled;

  @HiveField(9)
  bool notificationsEnabled;

  FocusSchedule({
    required this.id,
    required this.name,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.blockedApps,
    required this.days,
    this.isEnabled = true,
    this.notificationsEnabled = true,
  });

  TimeOfDay get startTime => TimeOfDay(hour: startHour, minute: startMinute);
  TimeOfDay get endTime => TimeOfDay(hour: endHour, minute: endMinute);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startHour': startHour,
        'startMinute': startMinute,
        'endHour': endHour,
        'endMinute': endMinute,
        'blockedApps': blockedApps,
        'days': days,
        'isEnabled': isEnabled,
        'notificationsEnabled': notificationsEnabled,
      };

  factory FocusSchedule.fromJson(Map<String, dynamic> json) => FocusSchedule(
        id: json['id'],
        name: json['name'],
        startHour: json['startHour'],
        startMinute: json['startMinute'],
        endHour: json['endHour'],
        endMinute: json['endMinute'],
        blockedApps: List<String>.from(json['blockedApps']),
        days: List<String>.from(json['days']),
        isEnabled: json['isEnabled'] ?? true,
        notificationsEnabled: json['notificationsEnabled'] ?? true,
      );
}
