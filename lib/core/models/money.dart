import 'package:intl/intl.dart';

/// Represents a monetary value in Bangladeshi Taka stored in integer minor units (paisa).
/// 1 Taka = 100 paisa.
///
/// This prevents any IEEE-754 floating-point inaccuracies during financial math.
class Money implements Comparable<Money> {
  final int paisa;

  const Money(this.paisa);

  static const Money zero = Money(0);

  factory Money.fromTaka(num taka) {
    return Money((taka * 100).round());
  }

  factory Money.fromPaisa(int paisa) {
    return Money(paisa);
  }

  /// Parses a string representation such as "1250", "1250.50", "৳1,250.00"
  factory Money.parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^\d.-]'), '');
    if (cleaned.isEmpty) return Money.zero;
    final value = double.tryParse(cleaned);
    if (value == null) return Money.zero;
    return Money.fromTaka(value);
  }

  double get asTaka => paisa / 100.0;

  bool get isZero => paisa == 0;
  bool get isPositive => paisa > 0;
  bool get isNegative => paisa < 0;

  Money operator +(Money other) => Money(paisa + other.paisa);
  Money operator -(Money other) => Money(paisa - other.paisa);
  Money operator *(num factor) => Money((paisa * factor).round());
  Money operator -() => Money(-paisa);

  bool operator >(Money other) => paisa > other.paisa;
  bool operator <(Money other) => paisa < other.paisa;
  bool operator >=(Money other) => paisa >= other.paisa;
  bool operator <=(Money other) => paisa <= other.paisa;

  @override
  int compareTo(Money other) => paisa.compareTo(other.paisa);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Money && runtimeType == other.runtimeType && paisa == other.paisa;

  @override
  int get hashCode => paisa.hashCode;

  /// Formats the money into a display string, e.g. "৳1,250.00" or "-৳500.00"
  String format({bool includeSymbol = true, String symbol = '৳'}) {
    final absTaka = (paisa.abs()) / 100.0;
    final formatter = NumberFormat('#,##0.00', 'en_US');
    final formatted = formatter.format(absTaka);
    final prefix = paisa < 0 ? '-' : '';
    if (includeSymbol) {
      return '$prefix$symbol$formatted';
    }
    return '$prefix$formatted';
  }

  /// Compact formatting for charts or narrow spaces, e.g. "৳1.5k" or "৳12.5k"
  String formatCompact({String symbol = '৳'}) {
    final absTaka = (paisa.abs()) / 100.0;
    final prefix = paisa < 0 ? '-' : '';
    if (absTaka >= 10000000) {
      return '$prefix$symbol${(absTaka / 10000000).toStringAsFixed(2)}Cr';
    } else if (absTaka >= 100000) {
      return '$prefix$symbol${(absTaka / 100000).toStringAsFixed(1)}L';
    } else if (absTaka >= 1000) {
      return '$prefix$symbol${(absTaka / 1000).toStringAsFixed(1)}k';
    }
    return format(symbol: symbol);
  }

  @override
  String toString() => format();
}
