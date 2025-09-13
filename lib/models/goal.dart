import 'package:hive/hive.dart';
part 'goal.g.dart';

@HiveType(typeId: 2)
class Goal extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String goalType; // 'time_limit' or 'app_opens'

  @HiveField(2)
  List<String> appPackageNames;

  @HiveField(3)
  int limit; // minutes for time_limit, opens for app_opens

  @HiveField(4)
  DateTime createdAt;

  @HiveField(5)
  String name;

  Goal({
    required this.id,
    required this.goalType,
    required this.appPackageNames,
    required this.limit,
    required this.createdAt,
    required this.name,
  });
}
