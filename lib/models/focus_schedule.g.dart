// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'focus_schedule.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FocusScheduleAdapter extends TypeAdapter<FocusSchedule> {
  @override
  final int typeId = 0;

  @override
  FocusSchedule read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FocusSchedule(
      id: fields[0] as String,
      name: fields[1] as String,
      startHour: fields[2] as int,
      startMinute: fields[3] as int,
      endHour: fields[4] as int,
      endMinute: fields[5] as int,
      blockedApps: (fields[6] as List).cast<String>(),
      days: (fields[7] as List).cast<String>(),
      isEnabled: fields[8] as bool,
      notificationsEnabled: fields[9] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, FocusSchedule obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.startHour)
      ..writeByte(3)
      ..write(obj.startMinute)
      ..writeByte(4)
      ..write(obj.endHour)
      ..writeByte(5)
      ..write(obj.endMinute)
      ..writeByte(6)
      ..write(obj.blockedApps)
      ..writeByte(7)
      ..write(obj.days)
      ..writeByte(8)
      ..write(obj.isEnabled)
      ..writeByte(9)
      ..write(obj.notificationsEnabled);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusScheduleAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
