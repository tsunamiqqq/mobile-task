import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_catalog_tests/providers/movie_provider.dart';
import 'package:movie_catalog_tests/widgets/movie_grid.dart';
import 'package:movie_catalog_tests/widgets/movie_search_bar.dart';
import 'package:provider/provider.dart';

Widget _buildSearchHarness(MovieProvider provider) {
  return ChangeNotifierProvider<MovieProvider>.value(
    value: provider,
    child: MaterialApp(
      home: Scaffold(
        body: Consumer<MovieProvider>(
          builder: (context, movieProvider, _) {
            return Column(
              children: <Widget>[
                const MovieSearchBar(),
                Expanded(
                  child: MovieGrid(movies: movieProvider.filteredMovies),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

void main() {
  group('MovieSearchBar Widget Tests', () {
    testWidgets('does not trigger search on 1 character', (tester) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildSearchHarness(provider));

      await tester.enterText(
        find.byKey(const Key('movie_search_field')),
        'Д',
      );
      await tester.pump();

      expect(provider.searchExecutions, 0);
      expect(provider.isSearching, isFalse);
      expect(provider.filteredMovies.length, provider.movies.length);
      expect(find.byKey(const Key('movie_search_loading')), findsNothing);
    });

    testWidgets('triggers search when entering 2 or more characters', (
      tester,
    ) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildSearchHarness(provider));

      await tester.enterText(
        find.byKey(const Key('movie_search_field')),
        'Дю',
      );
      await tester.pumpAndSettle();

      expect(provider.searchExecutions, 1);
      expect(provider.filteredMovies.length, 1);
      expect(find.text('Дюна'), findsOneWidget);
      expect(find.byKey(const Key('movie_card_5')), findsOneWidget);
    });

    testWidgets('clear button appears when text entered and clears search', (
      tester,
    ) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildSearchHarness(provider));

      expect(find.byKey(const Key('movie_search_clear_btn')), findsNothing);
      expect(find.byIcon(Icons.clear), findsNothing);

      await tester.enterText(
        find.byKey(const Key('movie_search_field')),
        'Початок',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('movie_search_clear_btn')), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsOneWidget);
      expect(provider.filteredMovies.length, 1);

      await tester.tap(find.byKey(const Key('movie_search_clear_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('movie_search_clear_btn')), findsNothing);
      expect(provider.searchQuery, isEmpty);
      expect(provider.filteredMovies.length, provider.movies.length);
    });

    testWidgets('shows loading indicator while search is in progress', (
      tester,
    ) async {
      final provider = MovieProvider(
        searchDelay: const Duration(milliseconds: 300),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildSearchHarness(provider));

      expect(find.byKey(const Key('movie_search_loading')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.enterText(
        find.byKey(const Key('movie_search_field')),
        'Мат',
      );
      await tester.pump();

      expect(provider.isSearching, isTrue);
      expect(find.byKey(const Key('movie_search_loading')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 350));

      expect(provider.isSearching, isFalse);
      expect(find.byKey(const Key('movie_search_loading')), findsNothing);
      expect(find.text('Матриця'), findsOneWidget);
    });

    testWidgets('displays No results when search returns empty list', (
      tester,
    ) async {
      final provider = MovieProvider(searchDelay: Duration.zero);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildSearchHarness(provider));

      await tester.enterText(
        find.byKey(const Key('movie_search_field')),
        'НеіснуючийФільмXYZ',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('movie_no_results')), findsOneWidget);
      expect(find.text('No results'), findsOneWidget);
      expect(find.byKey(const Key('movie_grid')), findsNothing);
    });
  });
}