import 'package:hive/hive.dart';

part 'group.g.dart';

@HiveType(typeId: 0)
class Group extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late List<String> memberIds;

  @HiveField(3)
  late String currency;

  Group({
    required this.id,
    required this.name,
    required this.memberIds,
    this.currency = 'UAH',
  });
}