import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/models/money.dart';

class SettingsRepository {
  static const String _keyThemeMode = 'settings_theme_mode';
  static const String _keyOpeningBalance = 'settings_opening_balance';
  static const String _keyCurrencyCode = 'settings_currency_code';
  static const String _keyCurrencySymbol = 'settings_currency_symbol';

  final SharedPreferences _prefs;

  SettingsRepository(this._prefs);

  ThemeMode getThemeMode() {
    final value = _prefs.getInt(_keyThemeMode);
    switch (value) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      case 0:
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    int value = 0;
    if (mode == ThemeMode.light) {
      value = 1;
    } else if (mode == ThemeMode.dark) {
      value = 2;
    }
    await _prefs.setInt(_keyThemeMode, value);
  }

  Money getOpeningBalance() {
    final paisa = _prefs.getInt(_keyOpeningBalance) ?? 0;
    return Money.fromPaisa(paisa);
  }

  Future<void> setOpeningBalance(Money balance) async {
    await _prefs.setInt(_keyOpeningBalance, balance.paisa);
  }

  String getCurrencySymbol() {
    return _prefs.getString(_keyCurrencySymbol) ?? '৳';
  }

  Future<void> setCurrencySymbol(String symbol) async {
    await _prefs.setString(_keyCurrencySymbol, symbol);
  }

  String getCurrencyCode() {
    return _prefs.getString(_keyCurrencyCode) ?? 'BDT';
  }

  Future<void> setCurrencyCode(String code) async {
    await _prefs.setString(_keyCurrencyCode, code);
  }

  Future<void> clearAllSettings() async {
    await _prefs.remove(_keyOpeningBalance);
    await _prefs.remove(_keyThemeMode);
  }
}
