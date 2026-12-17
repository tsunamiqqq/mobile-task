import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_catalog_tests/models/movie.dart';
import 'package:movie_catalog_tests/providers/movie_provider.dart';
import 'package:movie_catalog_tests/screens/movie_detail_screen.dart';
import 'package:movie_catalog_tests/widgets/rating_bar_display.dart';
import 'package:provider/provider.dart';

Movie _testMovie() {
  return Movie(
    id: 42,
    title: 'Тіні забутих предків',
    originalTitle: 'Shadows of Forgotten Ancestors',
    year: 1965,
    genre: 'Драма',
    rating: 7.8,
    description:
        'Поетична екранізація повісті Михайла Коцюбинського про кохання Івана та Марічки у Карпатах.',
    director: 'Сергій Параджанов',
    durationMin: 97,
    country: 'Україна',
    cast: const <String>[
      'Іван Миколайчук',
      'Лариса Кадочникова',
    ],
    imdbId: 'tt0058642',
    posterUrl: Uri.https('invalid.example', '/shadows.jpg').toString(),
  );
}

Widget _buildDetailHarness(MovieProvider provider, Movie movie) {
  return ChangeNotifierProvider<MovieProvider>.value(
    value: provider,
    child: MaterialApp(
      home: MovieDetailScreen(movie: movie),
    ),
  );
}

void main() {
  group('MovieDetailScreen Widget Tests', () {
    testWidgets('displays all movie fields accurately', (tester) async {
      final movie = _testMovie();
      final provider = MovieProvider(
        initialMovies: <Movie>[movie],
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildDetailHarness(provider, movie));
      await tester.pumpAndSettle();

      expect(find.text(movie.title), findsOneWidget);
      expect(find.text(movie.originalTitle), findsOneWidget);
      expect(find.text('${movie.year}'), findsOneWidget);
      expect(find.text(movie.genre), findsOneWidget);
      expect(find.text(movie.country), findsOneWidget);
      expect(find.text(movie.director), findsOneWidget);
      expect(find.text(movie.cast.join(', ')), findsOneWidget);
      expect(find.text('${movie.durationMin} хв'), findsOneWidget);
      expect(find.text(movie.description), findsOneWidget);
      expect(find.text('7.8 / 10'), findsOneWidget);
      expect(find.byKey(const Key('movie_imdb_url')), findsOneWidget);
      expect(find.text(movie.url), findsOneWidget);
      expect(find.byType(RatingBarDisplay), findsOneWidget);
    });

    testWidgets('favorite button toggles icon and updates MovieProvider', (
      tester,
    ) async {
      final movie = _testMovie();
      final provider = MovieProvider(
        initialMovies: <Movie>[movie],
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildDetailHarness(provider, movie));
      await tester.pumpAndSettle();

      expect(provider.isFavorite(movie.id), isFalse);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.text('Додати в обране'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('favorite_toggle_btn')));
      await tester.tap(find.byKey(const Key('favorite_toggle_btn')));
      await tester.pumpAndSettle();

      expect(provider.isFavorite(movie.id), isTrue);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsNothing);
      expect(find.text('В обраному'), findsOneWidget);

      await tester.tap(find.byKey(const Key('favorite_toggle_btn')));
      await tester.pumpAndSettle();

      expect(provider.isFavorite(movie.id), isFalse);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    });

    testWidgets('rating bar is non-clickable and read-only', (tester) async {
      final movie = _testMovie();
      final provider = MovieProvider(
        initialMovies: <Movie>[movie],
        searchDelay: Duration.zero,
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(_buildDetailHarness(provider, movie));
      await tester.pumpAndSettle();

      final ratingFinder = find.byKey(const Key('movie_rating_bar'));
      expect(ratingFinder, findsOneWidget);

      final ignorePointer = tester.widget<IgnorePointer>(ratingFinder);
      expect(ignorePointer.ignoring, isTrue);

      await tester.tap(ratingFinder, warnIfMissed: false);
      await tester.pump();

      expect(find.text('7.8 / 10'), findsOneWidget);
      expect(find.text('7.8'), findsOneWidget);
    });

    testWidgets(
      'share button copies real IMDb URL to clipboard and displays SnackBar',
      (tester) async {
        final movie = _testMovie();
        final provider = MovieProvider(
          initialMovies: <Movie>[movie],
          searchDelay: Duration.zero,
        );
        addTearDown(provider.dispose);

        String? copiedClipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedClipboardText = args['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(_buildDetailHarness(provider, movie));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('share_movie_btn')), findsOneWidget);
        expect(find.byIcon(Icons.share), findsOneWidget);

        await tester.tap(find.byKey(const Key('share_movie_btn')));
        await tester.pumpAndSettle();

        expect(
          copiedClipboardText,
          Uri.https('www.imdb.com', '/title/tt0058642/').toString(),
        );
        expect(
          find.text('Посилання на фільм ${movie.title} скопійовано'),
          findsOneWidget,
        );
        expect(find.text(movie.url), findsNWidgets(2));
      },
    );

    test('all catalog movies have real IMDb URLs and complete metadata', () {
      for (final movie in MovieProvider.defaultMovies) {
        expect(movie.originalTitle, isNotEmpty);
        expect(movie.country, isNotEmpty);
        expect(movie.cast, isNotEmpty);
        expect(movie.imdbId, matches(RegExp(r'^tt\d{7,8}$')));
        expect(
          movie.url,
          Uri.https('www.imdb.com', '/title/${movie.imdbId}/').toString(),
        );
      }
    });
  });
}