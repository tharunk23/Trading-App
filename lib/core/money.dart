import 'package:decimal/decimal.dart';

/// All money in the app is [Decimal]. Never `double`.

final Decimal _hundred = Decimal.fromInt(100);

/// Converts integer paise (e.g. 294560) to a Decimal rupee amount (2945.60).
Decimal paiseToDecimal(int paise) {
  final sign = paise < 0 ? '-' : '';
  final abs = paise.abs();
  final rupees = abs ~/ 100;
  final rem = (abs % 100).toString().padLeft(2, '0');
  return Decimal.parse('$sign$rupees.$rem');
}

/// (part / whole) * 100 rounded to [scale] places. Returns 0 when [whole] is 0.
Decimal percentOf(Decimal part, Decimal whole, {int scale = 2}) {
  if (whole == Decimal.zero) return Decimal.zero;
  return ((part * _hundred) / whole)
      .toDecimal(scaleOnInfinitePrecision: scale + 6)
      .round(scale: scale);
}

/// Indian-style grouping: 1234567.5 -> ₹12,34,567.50
String formatInr(Decimal value, {bool withSymbol = true, int scale = 2}) {
  final rounded = value.round(scale: scale);
  final negative = rounded < Decimal.zero;
  final parts = rounded.abs().toStringAsFixed(scale).split('.');
  final whole = _groupIndian(parts.first);
  final frac = parts.length > 1 ? '.${parts[1]}' : '';
  return '${negative ? '-' : ''}${withSymbol ? '₹' : ''}$whole$frac';
}

/// +1.50 / -1.50 / 0.00
String formatSigned(Decimal value, {int scale = 2}) {
  final rounded = value.round(scale: scale);
  final text = formatInr(rounded, withSymbol: false, scale: scale);
  return rounded > Decimal.zero ? '+$text' : text;
}

String formatPercent(Decimal pct) => '${formatSigned(pct)}%';

String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$lastThree';
}
