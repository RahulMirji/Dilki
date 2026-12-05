import 'package:intl/intl.dart';

/// Display only. Exact integer subunits remain authoritative for every financial operation.
String diamondAmount(int subunits, {int denomination = 1, String? locale}) {
  if (denomination <= 0) throw ArgumentError.value(denomination, 'denomination');
  final whole = subunits % denomination == 0;
  final format = NumberFormat.decimalPattern(locale)..maximumFractionDigits = whole ? 0 : 2;
  final value = format.format(subunits / denomination);
  return whole ? value : '≈$value';
}

/// Whole-diamond label for the Wallet balance and bundle cards.
/// Ledger and checkout keep exact subunits; halves round away from zero.
String roundedDiamondAmount(int subunits, {int denomination = 1, String? locale}) {
  if (denomination <= 0) throw ArgumentError.value(denomination, 'denomination');
  final magnitude = subunits.abs();
  var whole = magnitude ~/ denomination;
  if (magnitude % denomination >= (denomination + 1) ~/ 2) whole++;
  return NumberFormat.decimalPattern(locale).format(subunits < 0 ? -whole : whole);
}

/// Exact INR display; preserve paise whenever the amount is not a whole rupee.
String rupeeAmount(int paise, {String? locale}) => NumberFormat.simpleCurrency(
  locale: locale,
  name: 'INR',
  decimalDigits: paise % 100 == 0 ? 0 : 2,
).format(paise / 100);
