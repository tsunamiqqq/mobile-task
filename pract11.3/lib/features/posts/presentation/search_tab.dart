import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/post_card.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/post_model.dart';
import '../domain/posts_provider.dart';

class SearchTab extends StatefulWidget {
  final ValueChanged<PostModel> onOpenPost;
  final String? externalQuery;

  const SearchTab({
    super.key,
    required this.onOpenPost,
    this.externalQuery,
  });

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  static const List<String> _suggestedQueries = [
    'love',
    'history',
    'crime',
    'fiction',
    'classic',
    'magical',
  ];

  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final initial = widget.externalQuery;
    if (initial != null && initial.isNotEmpty) {
      final clean = initial.trim().replaceFirst(RegExp(r'^#+'), '');
      _controller.text = '#$clean';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PostsProvider>().searchByTag(clean);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant SearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.externalQuery;
    if (incoming != null &&
        incoming.isNotEmpty &&
        incoming != oldWidget.externalQuery) {
      final clean = incoming.trim().replaceFirst(RegExp(r'^#+'), '');
      final formatted = '#$clean';
      if (formatted != _controller.text) {
        _controller.text = formatted;
        _controller.selection = TextSelection.collapsed(
          offset: formatted.length,
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PostsProvider>().searchByTag(clean);
        }
      });
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 380), () {
      if (mounted) {
        context.read<PostsProvider>().searchPosts(value);
      }
    });
  }

  void _applySuggestion(String tag) {
    _debounce?.cancel();
    final clean = tag.trim().replaceFirst(RegExp(r'^#+'), '');
    final formatted = '#$clean';
    _controller.text = formatted;
    _controller.selection = TextSelection.collapsed(offset: formatted.length);
    setState(() {});
    context.read<PostsProvider>().searchByTag(clean);
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    context.read<PostsProvider>().clearSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();
    final currentUser = context.watch<AuthProvider>().user;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: TextField(
                controller: _controller,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  _debounce?.cancel();
                  context.read<PostsProvider>().searchPosts(value);
                },
                decoration: InputDecoration(
                  hintText: 'Пошук постів за словом або тегом...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFFE11D48),
                  ),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          onPressed: _clear,
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Очистити',
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFF3DFE2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFFE11D48),
                      width: 1.6,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _suggestedQueries.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final tag = _suggestedQueries[index];
                  final selected = postsProvider.selectedTag == tag;
                  return ChoiceChip(
                    label: Text('#$tag'),
                    selected: selected,
                    onSelected: (_) {
                      if (selected) {
                        _clear();
                      } else {
                        _applySuggestion(tag);
                      }
                    },
                    selectedColor: const Color(0xFFFFE4E6),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFFE11D48)
                          : const Color(0xFFF3DFE2),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? const Color(0xFFBE123C)
                          : const Color(0xFF6B5359),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _buildResults(postsProvider, currentUser?.id, currentUser?.fullName),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(
    PostsProvider postsProvider,
    int? currentUserId,
    String? currentUserName,
  ) {
    if (postsProvider.isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (postsProvider.searchError != null) {
      return ErrorView(
        message: postsProvider.searchError!,
        onRetry: () => postsProvider.searchPosts(_controller.text),
      );
    }

    if (postsProvider.searchQuery.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE4E6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.manage_search_rounded,
                  size: 34,
                  color: Color(0xFFE11D48),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Знайдіть цікаві публікації',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF28161A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Введіть ключове слово вище або оберіть популярний тег',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF7B5D64),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (postsProvider.searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 46,
                color: Color(0xFFBE123C),
              ),
              const SizedBox(height: 12),
              Text(
                'За запитом "${postsProvider.searchQuery}" нічого не знайдено',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF28161A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Спробуйте інше слово або перегляньте теги вище',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF7B5D64),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 6, bottom: 96),
      itemCount: postsProvider.searchResults.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
            child: Row(
              children: [
                Text(
                  'Знайдено: ${postsProvider.searchResults.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6B5359),
                  ),
                ),
                if (postsProvider.searchFromCache) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1E6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Пошук у кеші',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFBE123C),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        final post = postsProvider.searchResults[index - 1];
        final authorName =
            currentUserId != null && post.userId == currentUserId
                ? currentUserName
                : null;

        return PostCard(
          post: post,
          authorName: authorName,
          reaction: postsProvider.reactionForPost(post.id),
          onTap: () => widget.onOpenPost(post),
          onLike: () => postsProvider.toggleLike(post.id),
          onDislike: () => postsProvider.toggleDislike(post.id),
          onTagTap: _applySuggestion,
        );
      },
    );
  }
}