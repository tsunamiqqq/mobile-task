import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_catalog_tests/models/movie.dart';
import 'package:movie_catalog_tests/providers/movie_provider.dart';
import 'package:movie_catalog_tests/screens/movie_detail_screen.dart';
import 'package:movie_catalog_tests/widgets/movie_grid.dart';
import 'package:provider/provider.dart';

List<Movie> _sampleMovies() {
  return <Movie>[
    Movie(
      id: 1,
      title: 'Інтерстеллар',
      originalTitle: 'Interstellar',
      year: 2014,
      genre: 'Наукова фантастика',
      rating: 8.7,
      description: 'Космічна експедиція у пошуках нового дому.',
      director: 'Крістофер Нолан',
      durationMin: 169,
      imdbId: 'tt0816692',
      posterUrl: Uri.https('invalid.example', '/poster1.jpg').toString(),
    ),
    Movie(
      id: 2,
      title: 'Довбуш',
      originalTitle: 'Dovbush',
      year: 2023,
      genre: 'Історичний екшн',
      rating: 7.3,
      description: 'Історія карпатського опришка.',
      director: 'Олесь Санін',
      durationMin: 124,
      imdbId: 'tt21833376',
      posterUrl: Uri.https('invalid.example', '/poster2.jpg').toString(),
    ),
    Movie(
      id: 3,
      title: 'Початок',
      originalTitle: 'Inception',
      year: 2010,
      genre: 'Трилер',
      rating: 8.8,
      description: 'Подорож у багаторівневі сни.',
      director: 'Крістофер Нолан',
      durationMin: 148,
      imdbId: 'tt1375666',
      posterUrl: Uri.https('invalid.example', '/poster3.jpg').toString(),
    ),
  ];
}

Widget _buildGridHarness(MovieProvider provider) {
  return ChangeNotifierProvider<MovieProvider>.value(
    value: provider,
    child: MaterialApp(
      home: Scaffold(
        body: MovieGrid(movies: provider.movies),
      ),
    ),
  );
}

void main() {
  group('MovieGrid Widget Tests', () {
    testWidgets('uses 2 columns on phone viewport 400x800', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final provider = MovieProvider(
        initialMovies: _sampleMovies(),
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildGridHarness(provider));
      await tester.pumpAndSettle();

      final gridView = tester.widget<GridView>(
        find.byKey(const Key('movie_grid')),
      );
      final delegate =
          gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);

      final firstRect = tester.getRect(find.byKey(const Key('movie_card_1')));
      final secondRect = tester.getRect(find.byKey(const Key('movie_card_2')));
      final thirdRect = tester.getRect(find.byKey(const Key('movie_card_3')));

      expect(firstRect.top, closeTo(secondRect.top, 0.1));
      expect(secondRect.left, greaterThan(firstRect.right));
      expect(thirdRect.top, greaterThan(firstRect.bottom));
    });

    testWidgets('each movie card displays poster, title, and rating', (
      tester,
    ) async {
      final movies = _sampleMovies();
      final provider = MovieProvider(
        initialMovies: movies,
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildGridHarness(provider));
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsNWidgets(movies.length));
      expect(find.byIcon(Icons.star), findsNWidgets(movies.length));

      for (final movie in movies) {
        expect(find.byKey(Key('movie_card_${movie.id}')), findsOneWidget);
        expect(find.text(movie.title), findsOneWidget);
        expect(find.text(movie.rating.toStringAsFixed(1)), findsOneWidget);
      }
    });

    testWidgets('shows placeholder icon when poster fails to load', (
      tester,
    ) async {
      final movies = _sampleMovies();
      final provider = MovieProvider(
        initialMovies: movies,
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildGridHarness(provider));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.movie_outlined), findsNWidgets(movies.length));
      expect(find.byKey(const Key('poster_placeholder_1')), findsOneWidget);
      expect(find.byKey(const Key('poster_placeholder_2')), findsOneWidget);
      expect(find.byKey(const Key('poster_placeholder_3')), findsOneWidget);
    });

    testWidgets('tapping a movie card navigates to MovieDetailScreen', (
      tester,
    ) async {
      final movies = _sampleMovies();
      final provider = MovieProvider(
        initialMovies: movies,
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildGridHarness(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('movie_card_2')));
      await tester.pumpAndSettle();

      expect(find.byType(MovieDetailScreen), findsOneWidget);
      expect(find.text('Довбуш'), findsOneWidget);
      expect(find.text('Олесь Санін'), findsOneWidget);
    });
  });
}