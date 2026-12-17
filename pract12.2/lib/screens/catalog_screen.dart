import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/movie_provider.dart';
import '../widgets/movie_grid.dart';
import '../widgets/movie_search_bar.dart';
import 'favorites_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MovieProvider>();
    final favoritesCount = provider.favoriteIds.length;

    return Scaffold(
      backgroundColor: const Color(0xFF121016),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121016),
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFE11D48),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.local_movies_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _selectedIndex == 0 ? 'КіноКаталог' : 'Обрані фільми',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: <Widget>[
          Column(
            children: <Widget>[
              const MovieSearchBar(),
              Expanded(
                child: MovieGrid(movies: provider.filteredMovies),
              ),
            ],
          ),
          const FavoritesScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: const Color(0xFF1A1721),
        indicatorColor: const Color(0xFFE11D48).withValues(alpha: 0.22),
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: <NavigationDestination>[
          const NavigationDestination(
            key: Key('nav_catalog'),
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(
              Icons.movie_rounded,
              color: Color(0xFFE11D48),
            ),
            label: 'Каталог',
          ),
          NavigationDestination(
            key: const Key('nav_favorites'),
            icon: Badge(
              isLabelVisible: favoritesCount > 0,
              backgroundColor: const Color(0xFFE11D48),
              label: Text('$favoritesCount'),
              child: const Icon(Icons.favorite_outline),
            ),
            selectedIcon: Badge(
              isLabelVisible: favoritesCount > 0,
              backgroundColor: const Color(0xFFE11D48),
              label: Text('$favoritesCount'),
              child: const Icon(
                Icons.favorite,
                color: Color(0xFFE11D48),
              ),
            ),
            label: 'Обране',
          ),
        ],
      ),
    );
  }
}