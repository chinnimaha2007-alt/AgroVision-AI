import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('hi'), Locale('te')];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const _values = {
    'en': {
      'welcome': 'Grow smarter with AI',
      'login': 'Login',
      'signup': 'Create account',
      'home': 'Home',
      'ai': 'AI',
      'scan': 'Scan',
      'market': 'Market',
      'profile': 'Profile',
    },
    'hi': {
      'welcome': 'AI के साथ बेहतर खेती',
      'login': 'लॉगिन',
      'signup': 'खाता बनाएं',
      'home': 'होम',
      'ai': 'AI',
      'scan': 'स्कैन',
      'market': 'बाजार',
      'profile': 'प्रोफाइल',
    },
    'te': {
      'welcome': 'AI తో మెరుగైన వ్యవసాయం',
      'login': 'లాగిన్',
      'signup': 'ఖాతా సృష్టించండి',
      'home': 'హోమ్',
      'ai': 'AI',
      'scan': 'స్కాన్',
      'market': 'మార్కెట్',
      'profile': 'ప్రొఫైల్',
    },
  };

  String t(String key) =>
      _values[locale.languageCode]?[key] ?? _values['en']![key] ?? key;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (item) => item.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
