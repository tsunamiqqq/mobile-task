import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/error/app_exception.dart';
import '../../auth/domain/auth_provider.dart';
import '../domain/posts_provider.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  static const List<String> _quickTags = [
    'flutter',
    'life',
    'news',
    'tech',
    'travel',
    'thoughts',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _tagController = TextEditingController();
  final List<String> _selectedTags = ['flutter'];

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _addCustomTag() {
    final raw = _tagController.text.trim().toLowerCase().replaceAll('#', '');
    if (raw.isEmpty) {
      return;
    }
    final pieces = raw
        .split(RegExp(r'[\s,]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    setState(() {
      for (final tag in pieces) {
        if (!_selectedTags.contains(tag) && _selectedTags.length < 6) {
          _selectedTags.add(tag);
        }
      }
      _tagController.clear();
    });
  }

  void _toggleQuickTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else if (_selectedTags.length < 6) {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _addCustomTag();

    final user = context.read<AuthProvider>().user;
    if (user == null) {
      return;
    }

    FocusScope.of(context).unfocus();
    final postsProvider = context.read<PostsProvider>();

    try {
      await postsProvider.createPost(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        userId: user.id,
        tags: List<String>.from(_selectedTags),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пост успішно опубліковано'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Нова публікація',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Color(0xFFF3DFE2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Поділіться новиною зі спільнотою',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF28161A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Публікація надсилається через POST /posts/add та миттєво з\'являється у стрічці.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF7B5D64),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _titleController,
                        enabled: !postsProvider.isCreatingPost,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Заголовок',
                          hintText: 'Про що ваш пост?',
                          filled: true,
                          fillColor: const Color(0xFFFFFAF9),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть заголовок публікації';
                          }
                          if (value.trim().length < 3) {
                            return 'Заголовок має містити щонайменше 3 символи';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _bodyController,
                        enabled: !postsProvider.isCreatingPost,
                        maxLines: 5,
                        minLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Текст публікації',
                          hintText: 'Напишіть ваші думки або історію...',
                          alignLabelWithHint: true,
                          filled: true,
                          fillColor: const Color(0xFFFFFAF9),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть текст публікації';
                          }
                          if (value.trim().length < 10) {
                            return 'Текст має містити щонайменше 10 символів';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Теги',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF28161A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _tagController,
                              enabled: !postsProvider.isCreatingPost,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _addCustomTag(),
                              decoration: InputDecoration(
                                hintText: 'Додати власний тег...',
                                isDense: true,
                                filled: true,
                                fillColor: const Color(0xFFFFFAF9),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            onPressed:
                                postsProvider.isCreatingPost ? null : _addCustomTag,
                            child: const Text('Додати'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: _quickTags.map((tag) {
                          final selected = _selectedTags.contains(tag);
                          return FilterChip(
                            label: Text('#$tag'),
                            selected: selected,
                            onSelected: postsProvider.isCreatingPost
                                ? null
                                : (_) => _toggleQuickTag(tag),
                            selectedColor: const Color(0xFFFFE4E6),
                            checkmarkColor: const Color(0xFFE11D48),
                          );
                        }).toList(),
                      ),
                      if (_selectedTags.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _selectedTags.map((tag) {
                            return InputChip(
                              label: Text('#$tag'),
                              backgroundColor: const Color(0xFFFFEEF1),
                              labelStyle: const TextStyle(
                                color: Color(0xFFBE123C),
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                              onDeleted: postsProvider.isCreatingPost
                                  ? null
                                  : () {
                                      setState(() {
                                        _selectedTags.remove(tag);
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        onPressed: postsProvider.isCreatingPost ? null : _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: postsProvider.isCreatingPost
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.publish_rounded),
                        label: Text(
                          postsProvider.isCreatingPost
                              ? 'Публікація...'
                              : 'Опублікувати пост',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}