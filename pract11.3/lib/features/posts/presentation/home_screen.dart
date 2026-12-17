import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/offline_banner.dart';
import '../data/post_model.dart';
import '../domain/posts_provider.dart';
import 'create_post_screen.dart';
import 'feed_tab.dart';
import 'post_detail_screen.dart';
import 'profile_tab.dart';
import 'search_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  String? _pendingSearchTag;
  bool _initialLoaded = false;

  static const List<String> _titles = [
    'Стрічка',
    'Пошук',
    'Профіль',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoaded) {
      _initialLoaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PostsProvider>().loadFeed();
        }
      });
    }
  }

  void _openPostDetail(PostModel post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PostDetailScreen(post: post),
      ),
    );
  }

  void _openCreatePost() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CreatePostScreen(),
      ),
    );
  }

  void _handleTagSelected(String tag) {
    setState(() {
      _pendingSearchTag = tag;
      _selectedIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();
    final isOfflineSim = postsProvider.simulateOffline;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE11D48), Color(0xFFFB923C)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.forum_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _titles[_selectedIndex],
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: Color(0xFF28161A),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Tooltip(
              message: isOfflineSim
                  ? 'Вимкнути тестовий офлайн-режим'
                  : 'Увімкнути тестовий офлайн-режим для перевірки кешу Hive',
              child: ActionChip(
                avatar: Icon(
                  isOfflineSim
                      ? Icons.cloud_off_rounded
                      : Icons.cloud_done_rounded,
                  size: 16,
                  color: isOfflineSim
                      ? const Color(0xFFBE123C)
                      : const Color(0xFF059669),
                ),
                label: Text(
                  isOfflineSim ? 'Офлайн' : 'Онлайн',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isOfflineSim
                        ? const Color(0xFFBE123C)
                        : const Color(0xFF065F46),
                  ),
                ),
                backgroundColor: isOfflineSim
                    ? const Color(0xFFFFE4E6)
                    : const Color(0xFFECFDF5),
                side: BorderSide(
                  color: isOfflineSim
                      ? const Color(0xFFFDA4AF)
                      : const Color(0xFFA7F3D0),
                ),
                onPressed: () {
                  postsProvider.toggleSimulateOffline(!isOfflineSim);
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(
            isOffline: postsProvider.isOffline,
            isSimulated: postsProvider.simulateOffline,
            isFromCache: postsProvider.isFromCache,
            cachedAt: postsProvider.cachedAt,
            onAction: postsProvider.simulateOffline
                ? () => postsProvider.toggleSimulateOffline(false)
                : () => postsProvider.loadFeed(refresh: true),
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                FeedTab(
                  onOpenPost: _openPostDetail,
                  onTagSelected: _handleTagSelected,
                ),
                SearchTab(
                  onOpenPost: _openPostDetail,
                  externalQuery: _pendingSearchTag,
                ),
                ProfileTab(
                  onOpenPost: _openPostDetail,
                  onTagSelected: _handleTagSelected,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _selectedIndex != 1
          ? FloatingActionButton.extended(
              onPressed: _openCreatePost,
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Новий пост',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        indicatorColor: const Color(0xFFFFE4E6),
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(
              Icons.dynamic_feed_rounded,
              color: Color(0xFFE11D48),
            ),
            label: 'Стрічка',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(
              Icons.search_rounded,
              color: Color(0xFFE11D48),
            ),
            label: 'Пошук',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: Color(0xFFE11D48),
            ),
            label: 'Профіль',
          ),
        ],
      ),
    );
  }
}