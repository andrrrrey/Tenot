import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tenot/api/models.dart';
import 'package:tenot/l10n/l10n.dart';
import 'package:tenot/widgets/chat_widgets.dart';
import 'package:tenot/widgets/common.dart';
import 'package:tenot/widgets/language_switch.dart';
import 'package:tenot/widgets/phone_field.dart';

TextEditingValue _type(RuPhoneFormatter f, String oldText, String newText) =>
    f.formatEditUpdate(TextEditingValue(text: oldText), TextEditingValue(text: newText));

void main() {
  tearDown(() => L10n.current = lookupAppLocalizations(const Locale('ru')));

  group('маска телефона +7', () {
    test('разбор и форматирование', () {
      expect(nationalDigits('89001234567'), '9001234567');
      expect(nationalDigits('+7 (900) 123-45-67'), '9001234567');
      expect(nationalDigits('+74'), '4');
      expect(maskRuPhone('9001234567'), '+7 (900) 123-45-67');
      expect(maskRuPhone('900'), '+7 (900)');
      expect(toCanonicalPhone('+7 (900) 123-45-67'), '+79001234567');
      expect(toCanonicalPhone(''), '');
      expect(isCompleteRuPhone('+7 (900) 123-45'), isFalse);
      expect(formatPhone('+79001234567'), '+7 (900) 123-45-67');
    });

    test('ввод: вставка 8…, лишние цифры, стирание символа маски', () {
      final f = RuPhoneFormatter();
      expect(_type(f, '', '89001234567').text, '+7 (900) 123-45-67');
      expect(_type(f, '', '9').text, '+7 (9');
      expect(_type(f, '+7 (900) 123-45-67', '+7 (900) 123-45-678').text, '+7 (900) 123-45-67');
      // Стёрли дефис — уходит и цифра перед ним
      expect(_type(f, '+7 (900) 123-45', '+7 (900) 12345').text, '+7 (900) 123-4');
      // Нельзя ввести другой код страны: цифры идут в номер после +7
      expect(_type(f, '', '+44 123').text, '+7 (441) 23');
    });
  });

  test('EN: даты, цена в рублях, подписи категорий и полей', () {
    L10n.current = lookupAppLocalizations(const Locale('en'));
    expect(formatDate(DateTime(2026, 3, 5)), 'Mar 5');
    expect(formatPrice(1250000), '1,250,000\u00A0₽');
    final now = DateTime(2026, 12, 4, 12);
    expect(formatChatDay(DateTime(2026, 12, 4), now: now), 'Today');
    expect(formatChatDay(DateTime(2025, 11, 18), now: now), 'November 18, 2025');

    final cat = Category.fromJson({'id': 1, 'name': 'Транспорт', 'nameEn': 'Transport'});
    expect(cat.name, 'Transport');
    expect(cat.nameRu, 'Транспорт');
    expect(Category.fromJson({'id': 2, 'name': 'Услуги'}).name, 'Услуги'); // без перевода — RU
    final field = CategoryField.fromJson({
      'id': 3,
      'label': 'Коробка',
      'labelEn': 'Gearbox',
      'type': 'SELECT',
      'options': ['Механика', 'Автомат'],
      'optionsEn': ['Manual', 'Automatic'],
    });
    expect(field.label, 'Gearbox');
    expect(field.optionLabel('Автомат'), 'Automatic');
    expect(field.options, ['Механика', 'Автомат']); // значения для API остаются русскими
    final attr = ListingAttribute.fromJson({
      'categoryFieldId': 3,
      'textValue': 'Автомат',
      'field': {
        'label': 'Коробка',
        'labelEn': 'Gearbox',
        'options': ['Механика', 'Автомат'],
        'optionsEn': ['Manual', 'Automatic'],
      },
    })!;
    expect((attr.label, attr.value, attr.raw), ('Gearbox', 'Automatic', 'Автомат'));
  });

  test('RU: прежний формат', () {
    expect(formatDate(DateTime(2026, 3, 5)), '5 мар.');
    expect(formatPrice(1250000), '1\u00A0250\u00A0000\u00A0₽');
    expect(formatChatDay(DateTime(2025, 11, 18), now: DateTime(2026, 12, 4)), '18 ноября 2025');
  });

  testWidgets('переключатель языка меняет подписи и запоминает выбор', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final lc = LocaleController();
    String? saved;
    lc.onChanged = (c) => saved = c;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: lc,
        child: Consumer<LocaleController>(
          builder: (_, lc, _) => MaterialApp(
            key: ValueKey(lc.code),
            locale: lc.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: SettingsCard(decoration: const BoxDecoration())),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Настройки'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(L10n.current.settings, 'Settings');
    expect(saved, 'en');
    expect((await SharedPreferences.getInstance()).getString('tenot_locale'), 'en');
    expect(await LocaleController.loadSaved(), const Locale('en'));
  });

  test('в en.arb переведены все ключи ru.arb', () {
    Set<String> keys(String p) =>
        (jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>).keys.where((k) => !k.startsWith('@')).toSet();
    expect(keys('lib/l10n/app_en.arb'), keys('lib/l10n/app_ru.arb'));
  });
}
