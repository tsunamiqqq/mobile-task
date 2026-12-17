import 'package:hive/hive.dart';

part 'split.g.dart';

@HiveType(typeId: 3)
class Split {
  @HiveField(0)
  late String memberId;

  @HiveField(1)
  late double amount;

  @HiveField(2)
  late bool isPaid;

  Split({
    required this.memberId,
    required this.amount,
    this.isPaid = false,
  });
}