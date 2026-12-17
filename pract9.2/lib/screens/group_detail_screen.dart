import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../database/hive_service.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/member.dart';
import '../utils/settlement_optimizer.dart';
import 'add_expense_screen.dart';
import 'statistics_screen.dart';

class GroupDetailScreen extends StatefulWidget {
  final String groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  final HiveService _service = HiveService();

  void _showAddMemberDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Додати учасника'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Ім\'я'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final email = emailController.text.trim();
              final member = Member(
                id: const Uuid().v4(),
                name: name,
                email: email.isEmpty ? null : email,
              );
              await _service.addMember(member, widget.groupId);
              if (ctx.mounted) Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Додати'),
          ),
        ],
      ),
    );
  }

  List<Member> _getGroupMembers(Group group) {
    return group.memberIds
        .map((id) => _service.membersBox.get(id))
        .whereType<Member>()
        .toList();
  }

  Map<String, double> _calculateNetBalances(List<Member> members) {
    final net = <String, double>{for (final m in members) m.id: 0.0};

    for (var i = 0; i < members.length; i++) {
      for (var j = i + 1; j < members.length; j++) {
        final a = members[i].id;
        final b = members[j].id;
        final balAB = _service.calculateBalance(widget.groupId, a, b);
        if (balAB > 0) {
          net[a] = (net[a] ?? 0) - balAB;
          net[b] = (net[b] ?? 0) + balAB;
        } else if (balAB < 0) {
          final debt = -balAB;
          net[b] = (net[b] ?? 0) - debt;
          net[a] = (net[a] ?? 0) + debt;
        }
      }
    }
    return net;
  }

  @override
  Widget build(BuildContext context) {
    final group = _service.groupsBox.get(widget.groupId);
    if (group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Групу не знайдено')),
        body: const Center(child: Text('Група була видалена')),
      );
    }

    final members = _getGroupMembers(group);
    final memberNames = {for (final m in members) m.id: m.name};

    return Scaffold(
      appBar: AppBar(
        title: Text(group.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Статистика',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StatisticsScreen(
                    groupId: group.id,
                    groupName: group.name,
                    currency: group.currency,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Додати учасника',
            onPressed: _showAddMemberDialog,
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Expense>>(
        valueListenable: _service.expensesBox.listenable(),
        builder: (context, _, __) {
          final expenses = _service.getExpensesForGroup(group.id);
          final netBalances = _calculateNetBalances(members);
          final optimizedTransfers =
              SettlementOptimizer.minimizeTransactions(netBalances);

          final pairwiseDebts = <({String from, String to, double amount})>[];
          for (final mA in members) {
            for (final mB in members) {
              if (mA.id == mB.id) continue;
              final bal = _service.calculateBalance(group.id, mA.id, mB.id);
              if (bal > 0.01) {
                pairwiseDebts.add((
                  from: mA.id,
                  to: mB.id,
                  amount: double.parse(bal.toStringAsFixed(2)),
                ));
              }
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Учасники',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: members
                    .map((m) => Chip(label: Text(m.name)))
                    .toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                'Баланси',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (pairwiseDebts.isEmpty)
                const Text('Усі розрахунки закрито або боргів немає')
              else
                ...pairwiseDebts.map((d) {
                  final fromName = memberNames[d.from] ?? d.from;
                  final toName = memberNames[d.to] ?? d.to;
                  return Card(
                    child: ListTile(
                      title: Text(
                        '$fromName owes $toName: ${d.amount.toStringAsFixed(2)} ${group.currency}',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () async {
                          await _service.settleUpBetween(
                            group.id,
                            d.from,
                            d.to,
                          );
                          setState(() {});
                        },
                        child: const Text('Settle up'),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
              const Text(
                'Оптимізовані перекази',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              if (optimizedTransfers.isEmpty)
                const Text('Перекази не потрібні')
              else
                ...optimizedTransfers.map((t) {
                  final fromName = memberNames[t.fromMemberId] ?? t.fromMemberId;
                  final toName = memberNames[t.toMemberId] ?? t.toMemberId;
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.swap_horiz),
                    title: Text(
                      '$fromName → $toName: ${t.amount.toStringAsFixed(2)} ${group.currency}',
                    ),
                  );
                }),
              const SizedBox(height: 20),
              const Text(
                'Витрати',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (expenses.isEmpty)
                const Text('Витрат поки немає')
              else
                ...expenses.map((e) {
                  final payerName =
                      memberNames[e.paidByMemberId] ?? e.paidByMemberId;
                  return Card(
                    child: ListTile(
                      title: Text(e.description),
                      subtitle: Text(
                        'Оплатив: $payerName Категорія: ${e.category}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${e.amount.toStringAsFixed(2)} ${group.currency}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await _service.deleteExpense(e.id);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (members.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Спочатку додайте хоча б одного учасника'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddExpenseScreen(
                groupId: group.id,
                members: members,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Витрата'),
      ),
    );
  }
}