/// Currency defaults and amount formatting.
///
/// The product default currency is the Iranian rial: code `IRR`,
/// shown as `ریال` in Persian UI and `IRR` in English UI. It is never
/// shown as Toman and amounts are never converted — a stored amount is
/// displayed as the same number of rials. Multi-currency data keeps
/// working: any other code is displayed as-is.
///
/// Amounts arrive from the backend as decimal strings and are formatted
/// with string/[BigInt] arithmetic only, never through `double`, so
/// large rial amounts keep every digit.
library;

import 'jalali.dart' show isFaLocale, toFaDigits;

/// Default currency for new accounts, budgets, transactions, projects
/// and user settings.
const String defaultCurrencyCode = 'IRR';

/// Currencies offered by the currency pickers, default first. Existing
/// records with a code outside this list keep that code (the picker
/// adds it as an extra option); this list only bounds new choices.
const List<String> supportedCurrencyCodes = [
  'IRR',
  'USD',
  'EUR',
  'GBP',
  'AED',
  'TRY',
  'CNY',
  'JPY',
  'CHF',
  'CAD',
  'AUD',
];

/// Uppercased currency code, falling back to [defaultCurrencyCode]
/// when [code] is null or blank.
String normalizeCurrencyCode(String? code) {
  final normalized = code?.trim().toUpperCase() ?? '';
  return normalized.isEmpty ? defaultCurrencyCode : normalized;
}

/// Display label for a currency: `ریال` for IRR in Persian UI,
/// otherwise the ISO code (`IRR` in English UI).
String currencyLabel(String? code, String locale) {
  final normalized = normalizeCurrencyCode(code);
  if (normalized == defaultCurrencyCode && isFaLocale(locale)) return 'ریال';
  return normalized;
}

/// Formats a backend decimal-string [amount] for display, without the
/// currency label. Returns null when [amount] is null/blank/not a
/// decimal number, so callers can show their "unknown" copy.
///
/// IRR amounts have no decimals (rounded to the nearest rial if the
/// backend ever sends a fraction). Other currencies keep their
/// fraction with trailing zeros trimmed. Thousands are grouped
/// (`1,000,000` / `۱٬۰۰۰٬۰۰۰`).
String? formatMoneyAmount(String? amount, String? currencyCode, String locale) {
  if (amount == null) return null;
  final raw = amount.trim();
  final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(raw);
  if (match == null) return null;
  final negative = match.group(1) == '-';
  var integerPart = match.group(2)!;
  var fractionPart = match.group(3) ?? '';

  if (normalizeCurrencyCode(currencyCode) == defaultCurrencyCode) {
    // No decimals for rial: round half away from zero, exactly.
    if (fractionPart.isNotEmpty &&
        fractionPart.codeUnitAt(0) >= 0x35 /* '5' */) {
      integerPart = (BigInt.parse(integerPart) + BigInt.one).toString();
    }
    fractionPart = '';
  } else {
    fractionPart = fractionPart.replaceFirst(RegExp(r'0+$'), '');
  }

  integerPart = integerPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final fa = isFaLocale(locale);
  final grouped = _groupThousands(integerPart, fa ? '٬' : ',');
  var result =
      fractionPart.isEmpty ? grouped : '$grouped${fa ? '٫' : '.'}$fractionPart';
  if (negative && (integerPart != '0' || fractionPart.isNotEmpty)) {
    result = '-$result';
  }
  return fa ? toFaDigits(result) : result;
}

/// `'<amount> <label>'` for display, or [unknown] when there is no
/// usable amount. Example: fa `۱٬۰۰۰٬۰۰۰ ریال`, en `1,000,000 IRR`.
String formatMoney(String? amount, String? currencyCode, String locale,
    {required String unknown}) {
  final formatted = formatMoneyAmount(amount, currencyCode, locale);
  if (formatted == null) return unknown;
  return '$formatted ${currencyLabel(currencyCode, locale)}';
}

String _groupThousands(String digits, String separator) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
