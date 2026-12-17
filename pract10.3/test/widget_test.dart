import 'package:audit_log_system/database/audit_database.dart';
import 'package:audit_log_system/main.dart';
import 'package:audit_log_system/repositories/audit_log_repository.dart';
import 'package:audit_log_system/repositories/data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('Завантаження додатку, демо-дані та журнал аудиту', (tester) async {
    final testDb = AuditDatabase.forTesting(inMemoryDatabasePath);
    final dataRepo = DataRepository(db: testDb);
    final auditRepo = AuditLogRepository(db: testDb);

    await tester.runAsync(() async {
      await testDb.database;
    });

    addTearDown(() async {
      await tester.runAsync(() async {
        await testDb.close();
      });
    });

    await tester.pumpWidget(
      AuditLogSystemApp(
        dataRepository: dataRepo,
        auditLogRepository: auditRepo,
      ),
    );
    await _pumpUntilFound(tester, find.text('Користувачів поки що немає'));
    expect(find.text('Користувачів поки що немає'), findsOneWidget);

    await tester.tap(find.text('Заповнити демо-даними'));
    await tester.pump();
    await _pumpUntilFound(tester, find.text('Олена Коваленко'));
    expect(find.text('Олена Коваленко'), findsOneWidget);

    await tester.tap(find.text('Аудит'));
    await tester.pumpAndSettle();
    expect(find.text('DELETE'), findsWidgets);

    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();
    expect(find.text('Всього подій у журналі аудиту'), findsOneWidget);
    expect(find.text('Активних тригерів'), findsOneWidget);
    expect(find.text('6'), findsWidgets);
  });
}