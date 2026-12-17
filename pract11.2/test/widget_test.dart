import 'package:file_transfer_manager/core/network/dio_client.dart';
import 'package:file_transfer_manager/core/network/mock_file_server_adapter.dart';
import 'package:file_transfer_manager/core/storage/token_storage.dart';
import 'package:file_transfer_manager/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('authenticates with demo credentials and navigates top TabBar tabs',
      (WidgetTester tester) async {
    final tokenStorage = TokenStorage(inMemoryOnly: true);
    final mockAdapter = MockFileServerAdapter(
      chunkDelay: Duration.zero,
      requestDelay: Duration.zero,
    );
    final dioClient = DioClient(
      tokenStorage: tokenStorage,
      mockAdapter: mockAdapter,
      enablePrettyLogger: false,
    );

    await tester.pumpWidget(
      FileTransferManagerApp(
        tokenStorage: tokenStorage,
        dioClient: dioClient,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('OceanDrive'), findsOneWidget);
    expect(find.text('Увійти у хмарне сховище'), findsOneWidget);

    await tester.tap(find.text('Увійти у хмарне сховище'));
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Завантаження'), findsOneWidget);
    expect(find.text('Встановлення'), findsOneWidget);
    expect(find.text('Файли'), findsOneWidget);
    expect(find.text('Хмарне сховище'), findsOneWidget);

    await tester.tap(find.text('Завантаження'));
    await tester.pumpAndSettle();

    expect(find.text('Обрати файли з пристрою'), findsOneWidget);
    await tester.tap(find.text('+ Фото'));
    await tester.pumpAndSettle();

    expect(find.textContaining('ocean_photo_1.png'), findsOneWidget);

    await tester.tap(find.text('Встановлення'));
    await tester.pumpAndSettle();

    expect(find.text('Менеджер встановлення'), findsOneWidget);
    expect(find.text('Скачати всі файли'), findsOneWidget);
  });
}
