import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_catalog_tests/providers/movie_provider.dart';
import 'package:movie_catalog_tests/screens/favorites_screen.dart';
import 'package:movie_catalog_tests/screens/movie_detail_screen.dart';
import 'package:provider/provider.dart';

Widget _buildFavoritesHarness(MovieProvider provider) {
  return ChangeNotifierProvider<MovieProvider>.value(
    value: provider,
    child: const MaterialApp(
      home: Scaffold(
        body: FavoritesScreen(),
      ),
    ),
  );
}

void main() {
  group('FavoritesScreen Widget Tests', () {
    testWidgets('shows empty state when no favorites exist', (tester) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildFavoritesHarness(provider));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('favorites_empty_state')), findsOneWidget);
      expect(find.text('Список обраного порожній'), findsOneWidget);
      expect(find.byKey(const Key('favorites_list')), findsNothing);
    });

    testWidgets('displays favorite movies and removes movie on delete tap', (
      tester,
    ) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      provider.toggleFavorite(1);
      provider.toggleFavorite(2);

      await tester.pumpWidget(_buildFavoritesHarness(provider));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('favorites_list')), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
      expect(find.text('Інтерстеллар'), findsOneWidget);
      expect(find.text('Довбуш'), findsOneWidget);

      await tester.tap(find.byKey(const Key('remove_favorite_1')));
      await tester.pumpAndSettle();

      expect(provider.isFavorite(1), isFalse);
      expect(find.text('Інтерстеллар'), findsNothing);
      expect(find.text('Довбуш'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);

      await tester.tap(find.byKey(const Key('remove_favorite_2')));
      await tester.pumpAndSettle();

      expect(provider.favoriteMovies, isEmpty);
      expect(find.byKey(const Key('favorites_empty_state')), findsOneWidget);
      expect(find.text('Список обраного порожній'), findsOneWidget);
    });

    testWidgets('tapping a favorite movie opens MovieDetailScreen', (
      tester,
    ) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      provider.toggleFavorite(3);

      await tester.pumpWidget(_buildFavoritesHarness(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('favorite_item_3')));
      await tester.pumpAndSettle();

      expect(find.byType(MovieDetailScreen), findsOneWidget);
      expect(find.text('Початок'), findsOneWidget);
    });
  });
}