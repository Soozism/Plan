import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/utils/money.dart';

void main() {
  group('currency defaults', () {
    test('default currency is IRR (rial), first in the picker list', () {
      expect(defaultCurrencyCode, 'IRR');
      expect(supportedCurrencyCodes.first, 'IRR');
    });

    test('normalize falls back to IRR and uppercases', () {
      expect(normalizeCurrencyCode(null), 'IRR');
      expect(normalizeCurrencyCode(''), 'IRR');
      expect(normalizeCurrencyCode('  '), 'IRR');
      expect(normalizeCurrencyCode('usd'), 'USD');
      expect(normalizeCurrencyCode(' irr '), 'IRR');
    });

    test('label is ریال in fa and IRR in en, never Toman', () {
      expect(currencyLabel('IRR', 'fa'), 'ریال');
      expect(currencyLabel('IRR', 'en'), 'IRR');
      expect(currencyLabel(null, 'fa'), 'ریال');
      expect(currencyLabel('USD', 'fa'), 'USD');
      expect(currencyLabel('EUR', 'en'), 'EUR');
    });
  });

  group('formatMoneyAmount', () {
    test('IRR has no decimals and is grouped', () {
      expect(formatMoneyAmount('1000000.00', 'IRR', 'en'), '1,000,000');
      expect(formatMoneyAmount('1000000', 'IRR', 'en'), '1,000,000');
      expect(formatMoneyAmount('0.00', 'IRR', 'en'), '0');
      expect(formatMoneyAmount('-250000.00', 'IRR', 'en'), '-250,000');
    });

    test('IRR fraction rounds to the nearest rial without conversion', () {
      expect(formatMoneyAmount('100.50', 'IRR', 'en'), '101');
      expect(formatMoneyAmount('100.49', 'IRR', 'en'), '100');
      expect(formatMoneyAmount('99999999999999999999.99', 'IRR', 'en'),
          '100,000,000,000,000,000,000');
    });

    test('fa uses Persian digits and grouping', () {
      expect(formatMoneyAmount('1000000.00', 'IRR', 'fa'), '۱٬۰۰۰٬۰۰۰');
      expect(formatMoney('1000000.00', 'IRR', 'fa', unknown: '?'), '۱٬۰۰۰٬۰۰۰ ریال');
      expect(formatMoney('1000000.00', 'IRR', 'en', unknown: '?'), '1,000,000 IRR');
    });

    test('other currencies keep their fraction, trailing zeros trimmed', () {
      expect(formatMoneyAmount('12.34', 'USD', 'en'), '12.34');
      expect(formatMoneyAmount('12.340', 'USD', 'en'), '12.34');
      expect(formatMoneyAmount('1234.50', 'EUR', 'en'), '1,234.5');
      expect(formatMoney('12.34', 'USD', 'en', unknown: '?'), '12.34 USD');
    });

    test('unknown amounts return null / the unknown copy', () {
      expect(formatMoneyAmount(null, 'IRR', 'en'), isNull);
      expect(formatMoneyAmount('', 'IRR', 'en'), isNull);
      expect(formatMoneyAmount('abc', 'IRR', 'en'), isNull);
      expect(formatMoney(null, 'IRR', 'fa', unknown: 'نامشخص'), 'نامشخص');
    });
  });
}
