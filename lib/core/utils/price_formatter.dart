import 'package:intl/intl.dart';

/// Formats integer paise amounts for display.
class PriceFormatter {
  PriceFormatter._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final NumberFormat _number = NumberFormat.decimalPatternDigits(
    locale: 'en_IN',
    decimalDigits: 2,
  );

  /// 295000 -> "₹2,950.00"
  static String price(int paise) => _currency.format(paise / 100);

  /// 1230 -> "+12.30", -50 -> "-0.50"
  static String change(int paise) =>
      '${paise > 0
          ? '+'
          : paise < 0
          ? '-'
          : ''}${_number.format(paise.abs() / 100)}';

  /// 0.4213 -> "+0.42%"
  static String percent(double value) =>
      '${value > 0 ? '+' : ''}${value.toStringAsFixed(2)}%';
}
