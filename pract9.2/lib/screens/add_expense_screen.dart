import 'package:flutter/material.dart' hide Split;
import 'package:uuid/uuid.dart';
import '../database/hive_service.dart';
import '../models/expense.dart';
import '../models/member.dart';
import '../models/split.dart';

class AddExpenseScreen extends StatefulWidget {
  final String groupId;
  final List<Member> members;

  const AddExpenseScreen({
    super.key,
    required this.groupId,
    required this.members,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  final Map<String, TextEditingController> _customControllers = {};

  late String _paidById;
  String _category = 'Їжа та напої';
  bool _isEqualSplit = true;
  late Set<String> _selectedMemberIds;

  final List<String> _categories = const [
    'Їжа та напої',
    'Транспорт',
    'Житло',
    'Розваги',
    'Загальне',
  ];

  @override
  void initState() {
    super.initState();
    _paidById = widget.members.first.id;
    _selectedMemberIds = widget.members.map((m) => m.id).toSet();
    for (final m in widget.members) {
      _customControllers[m.id] = TextEditingController(text: '0.0');
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    for (final c in _customControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveExpense() async {
    final desc = _descController.text.trim();
    final totalAmount =
        double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0.0;

    if (desc.isEmpty || totalAmount <= 0 || _selectedMemberIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Заповніть опис, суму та оберіть учасників'),
        ),
      );
      return;
    }

    final splits = <Split>[];
    if (_isEqualSplit) {
      final share = totalAmount / _selectedMemberIds.length;
      for (final memberId in _selectedMemberIds) {
        splits.add(
          Split(
            memberId: memberId,
            amount: double.parse(share.toStringAsFixed(2)),
            isPaid: memberId == _paidById,
          ),
        );
      }
    } else {
      double customSum = 0.0;
      for (final memberId in _selectedMemberIds) {
        final rawText =
            _customControllers[memberId]?.text.replaceAll(',', '.') ?? '0';
        final val = double.tryParse(rawText) ?? 0.0;
        customSum += val;
        splits.add(
          Split(
            memberId: memberId,
            amount: val,
            isPaid: memberId == _paidById,
          ),
        );
      }
      if ((customSum - totalAmount).abs() > 0.05) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Сума власних часток ($customSum) не збігається із загальною ($totalAmount)',
            ),
          ),
        );
        return;
      }
    }

    final expense = Expense(
      id: const Uuid().v4(),
      groupId: widget.groupId,
      description: desc,
      amount: totalAmount,
      paidByMemberId: _paidById,
      splits: splits,
      date: DateTime.now(),
      category: _category,
    );

    await HiveService().addExpense(expense);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Додати витрату')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _descController,
            decoration: const InputDecoration(labelText: 'Опис витрати'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Загальна сума'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _paidById,
            decoration: const InputDecoration(labelText: 'Хто заплатив'),
            items: widget.members
                .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _paidById = val);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Категорія'),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _category = val);
            },
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Ділити порівну'),
            subtitle: Text(_isEqualSplit ? 'Equal split' : 'Custom amounts'),
            value: _isEqualSplit,
            onChanged: (val) => setState(() => _isEqualSplit = val),
          ),
          const Divider(),
          const Text(
            'Учасники розподілу:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...widget.members.map((m) {
            final checked = _selectedMemberIds.contains(m.id);
            return CheckboxListTile(
              value: checked,
              title: Text(m.name),
              subtitle: !_isEqualSplit && checked
                  ? TextField(
                      controller: _customControllers[m.id],
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Сума для учасника'),
                    )
                  : null,
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _selectedMemberIds.add(m.id);
                  } else {
                    _selectedMemberIds.remove(m.id);
                  }
                });
              },
            );
          }),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saveExpense,
            child: const Text('Зберегти витрату'),
          ),
        ],
      ),
    );
  }
}