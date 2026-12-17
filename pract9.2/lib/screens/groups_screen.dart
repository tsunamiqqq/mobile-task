import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../database/hive_service.dart';
import '../models/group.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  void _showCreateGroupDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedCurrency = 'UAH';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Нова група витрат'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Назва групи',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCurrency,
                decoration: const InputDecoration(labelText: 'Валюта'),
                items: const [
                  DropdownMenuItem(value: 'UAH', child: Text('UAH')),
                  DropdownMenuItem(value: 'USD', child: Text('USD')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => selectedCurrency = val);
                },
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
                final group = Group(
                  id: const Uuid().v4(),
                  name: name,
                  memberIds: [],
                  currency: selectedCurrency,
                );
                await HiveService().addGroup(group);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Створити'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = HiveService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Splitter'),
        actions: [
          IconButton(
            icon: const Icon(Icons.compress),
            tooltip: 'Оптимізувати сховище',
            onPressed: () async {
              await service.compactAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Hive boxes ущільнено')),
                );
              }
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Group>>(
        valueListenable: service.groupsBox.listenable(),
        builder: (context, Box<Group> box, _) {
          final groups = box.values.toList();
          if (groups.isEmpty) {
            return const Center(
              child: Text('Групи ще не створено. Натисніть "+" щоб додати.'),
            );
          }

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.groups)),
                title: Text(group.name),
                subtitle: Text(
                  'Учасників: ${group.memberIds.length} Валюта: ${group.currency}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupDetailScreen(groupId: group.id),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateGroupDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}