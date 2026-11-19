import 'package:phone_numbers_parser/metadata.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// The only country sign-in takes: India. Product decision (30 Oct 2026): 02 shows +91 and the
/// country can't be changed, so there is no country list.
abstract final class SignInCountry {
  static const isoCode = IsoCode.IN;

  /// ISO 3166-1 alpha-2 code, for the flag ("IN").
  static String get iso => isoCode.name;

  /// Dial code without the plus sign ("91"), from the phone number metadata.
  static String get dialCode => metadataByIsoCode[isoCode]!.countryCode;
}
