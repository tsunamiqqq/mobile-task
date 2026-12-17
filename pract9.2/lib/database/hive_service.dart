import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/member.dart';
import '../models/split.dart';

class HiveService {
  static final HiveService _instance = HiveService._internal();
  factory HiveService() => _instance;
  HiveService._internal();

  static const String groupsBoxName = 'groups_box';
  static const String membersBoxName = 'members_box';
  static const String expensesBoxName = 'expenses_box';

  Box<Group> get groupsBox => Hive.box<Group>(groupsBoxName);
  Box<Member> get membersBox => Hive.box<Member>(membersBoxName);
  Box<Expense> get expensesBox => Hive.box<Expense>(expensesBoxName);

  Future<void> init() async {
    try {
      await Hive.initFlutter();

      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(GroupAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(MemberAdapter());
      }
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(ExpenseAdapter());
      }
      if (!Hive.isAdapterRegistered(3)) {
        Hive.registerAdapter(SplitAdapter());
      }

      await Future.wait([
        Hive.openBox<Group>(groupsBoxName),
        Hive.openBox<Member>(membersBoxName),
        Hive.openBox<Expense>(expensesBoxName),
      ]);
    } catch (e, stack) {
      debugPrint('Hive initialization error: $e\n$stack');
      rethrow;
    }
  }

  Future<void> compactAll() async {
    await Future.wait([
      groupsBox.compact(),
      membersBox.compact(),
      expensesBox.compact(),
    ]);
  }

  Future<void> addGroup(Group group) async {
    await groupsBox.put(group.id, group);
  }

  Future<void> deleteGroup(String groupId) async {
    final expensesToDelete = expensesBox.values
        .where((e) => e.groupId == groupId)
        .map((e) => e.id)
        .toList();
    await expensesBox.deleteAll(expensesToDelete);
    await groupsBox.delete(groupId);
  }

  Future<void> addMember(Member member, String? groupId) async {
    await membersBox.put(member.id, member);
    if (groupId != null) {
      final group = groupsBox.get(groupId);
      if (group != null && !group.memberIds.contains(member.id)) {
        group.memberIds = [...group.memberIds, member.id];
        await group.save();
      }
    }
  }

  Future<void> addExpense(Expense expense) async {
    await expensesBox.put(expense.id, expense);
  }

  Future<void> updateExpense(Expense expense) async {
    await expensesBox.put(expense.id, expense);
  }

  Future<void> deleteExpense(String expenseId) async {
    await expensesBox.delete(expenseId);
  }

  List<Expense> getExpensesForGroup(String groupId) {
    final list = expensesBox.values
        .where((e) => e.groupId == groupId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double calculateBalance(String groupId, String memberA, String memberB) {
    if (memberA == memberB) return 0.0;

    final expenses = getExpensesForGroup(groupId);
    double aPaidForB = 0.0;
    double bPaidForA = 0.0;

    for (final expense in expenses) {
      if (expense.paidByMemberId == memberB) {
        for (final split in expense.splits) {
          if (split.memberId == memberA && !split.isPaid) {
            aPaidForB += split.amount;
          }
        }
      } else if (expense.paidByMemberId == memberA) {
        for (final split in expense.splits) {
          if (split.memberId == memberB && !split.isPaid) {
            bPaidForA += split.amount;
          }
        }
      }
    }

    return aPaidForB - bPaidForA;
  }

  Future<void> settleUpBetween(
    String groupId,
    String fromMemberId,
    String toMemberId,
  ) async {
    final expenses = getExpensesForGroup(groupId);
    for (final expense in expenses) {
      bool changed = false;
      if (expense.paidByMemberId == toMemberId) {
        for (final split in expense.splits) {
          if (split.memberId == fromMemberId && !split.isPaid) {
            split.isPaid = true;
            changed = true;
          }
        }
      }
      if (changed) {
        await expense.save();
      }
    }
  }
}