import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Поддерживаемые языки интерфейса: русский (по умолчанию) и английский.
const supportedAppLocales = [Locale('ru'), Locale('en')];

/// Строки для кода без BuildContext (модели, API-клиент): по текущему языку приложения.
class L10n {
  L10n._();
  static AppLocalizations current = lookupAppLocalizations(const Locale('ru'));

  static bool get isEn => current.localeName == 'en';

  /// EN-вариант строки, если интерфейс английский и перевод заполнен.
  static String pick(String ru, String? en) => isEn && en != null && en.trim().isNotEmpty ? en : ru;
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Текущий язык приложения; выбор сохраняется между запусками.
class LocaleController extends ChangeNotifier {
  LocaleController({Locale initial = const Locale('ru')}) : _locale = initial {
    L10n.current = lookupAppLocalizations(initial);
  }

  static const _prefsKey = 'tenot_locale';

  Locale _locale;
  Locale get locale => _locale;
  String get code => _locale.languageCode;

  /// Вызывается после смены языка (например, чтобы сохранить его в профиле на сервере).
  void Function(String code)? onChanged;

  static Future<Locale> loadSaved() async {
    try {
      final code = (await SharedPreferences.getInstance()).getString(_prefsKey);
      if (code == 'en' || code == 'ru') return Locale(code!);
    } catch (_) {}
    return const Locale('ru');
  }

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode == _locale.languageCode) return;
    _locale = Locale(locale.languageCode);
    L10n.current = lookupAppLocalizations(_locale);
    notifyListeners();
    onChanged?.call(code);
    try {
      await (await SharedPreferences.getInstance()).setString(_prefsKey, code);
    } catch (_) {}
  }
}
