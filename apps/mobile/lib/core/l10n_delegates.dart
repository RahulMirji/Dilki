import 'package:country_picker/country_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';

/// The localization delegates of the app (and of the golden harness, which must not pull in
/// the router and every screen through `app.dart`).
const appLocalizationsDelegates = <LocalizationsDelegate<Object>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  CountryLocalizations.delegate,
];
