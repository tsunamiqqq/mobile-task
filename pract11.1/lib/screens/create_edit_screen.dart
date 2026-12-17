import 'package:flutter/material.dart';

import '../constants/api_constants.dart';
import '../models/author.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../widgets/rich_body_text.dart';

class CreateEditScreen extends StatefulWidget {
  final ApiService apiService;
  final List<Author> authors;
  final int currentUserId;
  final Post? existingPost;

  const CreateEditScreen({
    super.key,
    required this.apiService,
    required this.authors,
    required this.currentUserId,
    this.existingPost,
  });

  @override
  State<CreateEditScreen> createState() => _CreateEditScreenState();
}

class _CreateEditScreenState extends State<CreateEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late int _selectedUserId;
  bool _isSubmitting = false;
  bool _showPreview = false;

  bool get _isEditing => widget.existingPost != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existingPost?.title ?? '',
    );
    _bodyController = TextEditingController(
      text: widget.existingPost?.body ?? '',
    );
    _selectedUserId = widget.existingPost?.userId ?? widget.currentUserId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _applyFormatting(String prefix, [String suffix = '']) {
    final text = _bodyController.text;
    final selection = _bodyController.selection;

    if (!selection.isValid) {
      final insertion = '$prefixтекст$suffix';
      _bodyController.text = '$text$insertion';
      setState(() {});
      return;
    }

    final start = selection.start;
    final end = selection.end;
    final selectedText =
        start == end ? 'текст' : text.substring(start, end);
    final replacement = '$prefix$selectedText$suffix';
    final nextText = text.replaceRange(start, end, replacement);

    _bodyController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + replacement.length),
    );
    setState(() {});
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final draft = Post(
        id: widget.existingPost?.id ?? 0,
        userId: _selectedUserId,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
      );

      final Post saved;
      if (_isEditing) {
        saved = await widget.apiService.updatePost(draft);
      } else {
        saved = await widget.apiService.createPost(draft);
      }

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final titleLen = _titleController.text.trim().length;
    final bodyLen = _bodyController.text.trim().length;
    final titleOk = titleLen >= ApiConstants.minTitleLength;
    final bodyOk = bodyLen >= ApiConstants.minBodyLength;

    final userIds = widget.authors.isNotEmpty
        ? widget.authors.map((a) => a.id).toList()
        : List<int>.generate(10, (i) => i + 1);

    String authorLabel(int id) {
      for (final author in widget.authors) {
        if (author.id == id) {
          return '${author.name} (#$id)';
        }
      }
      return 'Автор #$id';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Редагувати пост' : 'Новий пост'),
        actions: [
          IconButton(
            tooltip: _showPreview ? 'Редактор' : 'Попередній перегляд',
            icon: Icon(_showPreview ? Icons.edit_outlined : Icons.visibility_outlined),
            onPressed: () {
              setState(() => _showPreview = !_showPreview);
            },
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            DropdownButtonFormField<int>(
              initialValue: userIds.contains(_selectedUserId)
                  ? _selectedUserId
                  : userIds.first,
              decoration: const InputDecoration(
                labelText: 'Автор поста',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              items: userIds
                  .map(
                    (id) => DropdownMenuItem<int>(
                      value: id,
                      child: Text(authorLabel(id)),
                    ),
                  )
                  .toList(),
              onChanged: _isEditing
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedUserId = value);
                      }
                    },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Заголовок поста *',
                hintText: 'Мінімум ${ApiConstants.minTitleLength} символів',
                prefixIcon: const Icon(Icons.title_outlined),
                border: const OutlineInputBorder(),
                counterText: '',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.length < ApiConstants.minTitleLength) {
                  return 'Мінімум ${ApiConstants.minTitleLength} символів для заголовка';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '$titleLen / мін. ${ApiConstants.minTitleLength} символів',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: titleOk
                        ? Colors.green.shade700
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.format_bold, size: 16),
                  label: const Text('Жирний'),
                  onPressed: () => _applyFormatting('**', '**'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.format_italic, size: 16),
                  label: const Text('Курсив'),
                  onPressed: () => _applyFormatting('*', '*'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.code, size: 16),
                  label: const Text('Код'),
                  onPressed: () => _applyFormatting('`', '`'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.title, size: 16),
                  label: const Text('Заголовок'),
                  onPressed: () => _applyFormatting('\n# '),
                ),
                ActionChip(
                  avatar: const Icon(Icons.format_list_bulleted, size: 16),
                  label: const Text('Список'),
                  onPressed: () => _applyFormatting('\n- '),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _bodyController,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Текст поста *',
                hintText:
                    'Мінімум ${ApiConstants.minBodyLength} символів. Підтримується **жирний**, *курсив*, `код`, # заголовок, - список.',
                border: const OutlineInputBorder(),
                alignLabelWithHint: true,
                counterText: '',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.length < ApiConstants.minBodyLength) {
                  return 'Мінімум ${ApiConstants.minBodyLength} символів для тексту поста';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '$bodyLen / мін. ${ApiConstants.minBodyLength} символів',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: bodyOk
                        ? Colors.green.shade700
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (_showPreview && _bodyController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Попередній перегляд форматування',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: RichBodyText(text: _bodyController.text.trim()),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isEditing ? Icons.save_outlined : Icons.publish),
              label: Text(
                _isEditing ? 'Зберегти зміни' : 'Опублікувати пост',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
