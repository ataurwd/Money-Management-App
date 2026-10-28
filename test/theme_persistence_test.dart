import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/core/models/money.dart';
import 'package:hisab/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Settings & Theme Persistence Tests', () {
    test('Persists and retrieves theme mode choices', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepository(prefs);

      // Default is System
      expect(repo.getThemeMode(), ThemeMode.system);

      // Set to Light
      await repo.setThemeMode(ThemeMode.light);
      expect(repo.getThemeMode(), ThemeMode.light);

      // Set to Dark
      await repo.setThemeMode(ThemeMode.dark);
      expect(repo.getThemeMode(), ThemeMode.dark);

      // Set back to System
      await repo.setThemeMode(ThemeMode.system);
      expect(repo.getThemeMode(), ThemeMode.system);
    });

    test('Persists and retrieves opening balance', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepository(prefs);

      expect(repo.getOpeningBalance(), Money.zero);

      await repo.setOpeningBalance(Money.fromTaka(15000));
      expect(repo.getOpeningBalance(), Money.fromTaka(15000));
      expect(repo.getOpeningBalance().paisa, 1500000);
    });
  });
}
