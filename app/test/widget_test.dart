import 'package:finora/app.dart';
import 'package:finora/data/database.dart';
import 'package:finora/data/repository.dart';
import 'package:finora/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  testWidgets('pengguna baru melihat onboarding berbahasa Indonesia', (
    tester,
  ) async {
    late AppState state;
    await tester.runAsync(() async {
      final db = await openFinoraDatabase(
        factory: databaseFactoryFfiNoIsolate,
        path: inMemoryDatabasePath,
      );
      state = AppState(FinoraRepository(db));
      await state.reload();
    });

    await tester.pumpWidget(FinoraApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('FINORA'), findsOneWidget);
    expect(find.text('Profil Anda'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });
}
