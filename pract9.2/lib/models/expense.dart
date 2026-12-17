import 'package:hive/hive.dart';
import 'split.dart';

part 'expense.g.dart';

@HiveType(typeId: 2)
class Expense extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String groupId;

  @HiveField(2)
  late String description;

  @HiveField(3)
  late double amount;

  @HiveField(4)
  late String paidByMemberId;

  @HiveField(5)
  late List<Split> splits;

  @HiveField(6)
  late DateTime date;

  @HiveField(7)
  late String category;

  Expense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.paidByMemberId,
    required this.splits,
    required this.date,
    this.category = 'Загальне',
  });
}