import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:movie_catalog_tests/main.dart';
import 'package:movie_catalog_tests/providers/movie_provider.dart';
import 'package:movie_catalog_tests/screens/movie_detail_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Movie Catalog Integration Tests', () {
    testWidgets(
      'full flow: launch, search, open details, add to favorites, verify and remove',
      (tester) async {
        final provider = MovieProvider(
          searchDelay: const Duration(milliseconds: 50),
        );
        addTearDown(provider.dispose);

        await tester.pumpWidget(MovieCatalogApp(provider: provider));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('movie_grid')), findsOneWidget);
        expect(find.byKey(const Key('movie_search_field')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('movie_search_field')),
          'Довбуш',
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('movie_card_2')), findsOneWidget);
        expect(find.text('Довбуш'), findsWidgets);

        await tester.tap(find.byKey(const Key('movie_card_2')));
        await tester.pumpAndSettle();

        expect(find.byType(MovieDetailScreen), findsOneWidget);
        expect(find.text('Олесь Санін'), findsOneWidget);
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('favorite_toggle_btn')),
        );
        await tester.tap(find.byKey(const Key('favorite_toggle_btn')));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.favorite), findsOneWidget);
        expect(find.text('В обраному'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_favorites')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('favorites_list')), findsOneWidget);
        expect(find.byKey(const Key('favorite_item_2')), findsOneWidget);
        expect(find.text('Довбуш'), findsWidgets);

        await tester.tap(find.byKey(const Key('remove_favorite_2')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('favorite_item_2')), findsNothing);
        expect(find.byKey(const Key('favorites_empty_state')), findsOneWidget);
        expect(find.text('Список обраного порожній'), findsOneWidget);
      },
    );
  });
}