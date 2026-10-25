import 'package:country_picker/country_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// A country the phone field can use: reference data from `country_picker` (names, dial
/// codes) joined with `phone_numbers_parser` (validation and formatting).
class CountryOption {
  const CountryOption({required this.iso, required this.isoCode, required this.dialCode, required this.englishName});

  final String iso;
  final IsoCode isoCode;

  /// Dial code without the plus sign ("91").
  final String dialCode;
  final String englishName;

  String displayName(BuildContext context) =>
      CountryLocalizations.of(context)?.countryName(countryCode: iso) ?? englishName;

  @override
  bool operator ==(Object other) => other is CountryOption && other.iso == iso;

  @override
  int get hashCode => iso.hashCode;
}

abstract final class CountryCatalog {
  static final Map<String, IsoCode> _iso = IsoCode.values.asNameMap();
  static List<CountryOption>? _all;

  /// Every country that both packages know, keyed by ISO code.
  static List<CountryOption> get all => _all ??= [
    for (final c in CountryService().getAll())
      if (_iso[c.countryCode.toUpperCase()] case final iso?)
        CountryOption(iso: c.countryCode.toUpperCase(), isoCode: iso, dialCode: c.phoneCode, englishName: c.name),
  ];

  static CountryOption? byIso(String? iso) {
    if (iso == null) return null;
    final code = iso.toUpperCase();
    for (final c in all) {
      if (c.iso == code) return c;
    }
    return null;
  }

  /// The picker order: the selected country, then the server's priority list, then the rest
  /// by name in the current language.
  static List<CountryOption> ordered(
    BuildContext context, {
    CountryOption? selected,
    List<String> priority = const [],
  }) {
    final out = <CountryOption>[];
    final seen = <String>{};
    void add(CountryOption? c) {
      if (c != null && seen.add(c.iso)) out.add(c);
    }

    add(selected);
    for (final iso in priority) {
      add(byIso(iso));
    }
    final rest = [...all]..sort((a, b) => a.displayName(context).compareTo(b.displayName(context)));
    rest.forEach(add);
    return out;
  }

  static bool matches(BuildContext context, CountryOption c, String query) {
    final q = query.trim().toLowerCase().replaceFirst('+', '');
    if (q.isEmpty) return true;
    return c.displayName(context).toLowerCase().contains(q) ||
        c.englishName.toLowerCase().contains(q) ||
        c.dialCode.startsWith(q) ||
        c.iso.toLowerCase() == q;
  }
}
