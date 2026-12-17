import 'package:flutter/material.dart';
import '../database/hive_service.dart';
import '../widgets/balance_pie_chart.dart';

class StatisticsScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String currency;

  const StatisticsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final service = HiveService();
    final group = service.groupsBox.get(groupId);
    final expenses = service.getExpensesForGroup(groupId);

    final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount);

    final byMember = <String, double>{};
    final byCategory = <String, double>{};

    for (final e in expenses) {
      byMember[e.paidByMemberId] = (byMember[e.paidByMemberId] ?? 0) + e.amount;
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }

    const palette = [
      Colors.teal,
      Colors.orange,
      Colors.blue,
      Colors.purple,
      Colors.redAccent,
      Colors.green,
    ];

    final memberIds = group?.memberIds ?? byMember.keys.toList();
    final slices = <PieSlice>[];
    for (var i = 0; i < memberIds.length; i++) {
      final id = memberIds[i];
      final memberName = service.membersBox.get(id)?.name ?? id;
      slices.add(
        PieSlice(
          label: memberName,
          value: byMember[id] ?? 0,
          color: palette[i % palette.length],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Статистика: $groupName')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: const Text('Загальні витрати'),
              trailing: Text(
                '${totalExpenses.toStringAsFixed(2)} $currency',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Витрати по учасниках',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          BalancePieChart(slices: slices),
          const SizedBox(height: 24),
          const Text(
            'По категоріях',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...byCategory.entries.map(
            (entry) => ListTile(
              title: Text(entry.key),
              trailing: Text('${entry.value.toStringAsFixed(2)} $currency'),
            ),
          ),
        ],
      ),
    );
  }
}