import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';

void main() {
  test('price uses Indian grouping and 2 decimals', () {
    expect(PriceFormatter.price(0), '₹0.00');
    expect(PriceFormatter.price(5), '₹0.05');
    expect(PriceFormatter.price(46500), '₹465.00');
    expect(PriceFormatter.price(295099), '₹2,950.99');
    expect(PriceFormatter.price(10000000), '₹1,00,000.00');
    expect(PriceFormatter.price(123456789012), '₹1,23,45,67,890.12');
  });

  test('change is signed', () {
    expect(PriceFormatter.change(1230), '+12.30');
    expect(PriceFormatter.change(-50), '-0.50');
    expect(PriceFormatter.change(0), '0.00');
    expect(PriceFormatter.change(-12345678), '-1,23,456.78');
  });

  test('percent is signed and never shows -0.00%', () {
    expect(PriceFormatter.percent(0.4213), '+0.42%');
    expect(PriceFormatter.percent(-2.5), '-2.50%');
    expect(PriceFormatter.percent(0), '0.00%');
    expect(PriceFormatter.percent(-0.001), '0.00%');
    expect(PriceFormatter.percent(0.004), '0.00%');
    expect(PriceFormatter.percent(0.005), '+0.01%');
  });
}
