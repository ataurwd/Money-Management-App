import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/app/app.dart';
import 'package:hisab/app/providers.dart';
import 'package:hisab/data/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  testWidgets('Hisab app smoke test loads dashboard correctly', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    late AppDatabase db;
    await tester.runAsync(() async {
      db = AppDatabase();
      await db.init(
        customFactory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const HisabApp(),
      ),
    );

    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 300));
    });

    await tester.pump();

    // Verify app title and branding elements appear
    expect(find.text('Hisab'), findsWidgets);
    expect(find.text('Every Taka, Accounted For.'), findsWidgets);

    await tester.runAsync(() async {
      await db.close();
    });
  });
}
