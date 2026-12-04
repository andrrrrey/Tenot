import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:tenot/api/api.dart';
import 'package:tenot/api/models.dart';
import 'package:tenot/l10n/l10n.dart';
import 'package:tenot/screens/legal_profile_screen.dart';
import 'package:tenot/state/session.dart';
import 'package:tenot/util/legal.dart';

class _MemoryStorage extends TokenStorage {
  String? token = 'tok';
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String? t) async => token = t;
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

// Публичные реквизиты ПАО Сбербанк; р/с, ИНН и ОГРНИП ИП — с рассчитанными контрольными цифрами
const _company = {
  'name': ' ПАО  Сбербанк ',
  'inn': '7707 083 893',
  'kpp': '773601001',
  'ogrn': '1027700132195',
  'legalAddress': 'г. Москва, ул. Вавилова, д. 19',
  'bankName': 'ПАО Сбербанк',
  'bik': '044525225',
  'bankAccount': '40702810938000012345',
  'corrAccount': '30101810400000000225',
  'email': '',
};

void main() {
  group('валидаторы реквизитов', () {
    test('контрольные суммы', () {
      expect(isValidInn('7707083893', LegalKind.company), isTrue);
      expect(isValidInn('7707083894'), isFalse);
      expect(isValidInn('7707083893', LegalKind.entrepreneur), isFalse);
      expect(isValidInn('500123456750', LegalKind.entrepreneur), isTrue);
      expect(isValidInn('500123456750', LegalKind.company), isFalse);
      expect(isValidOgrn('1027700132195', LegalKind.company), isTrue);
      expect(isValidOgrn('1027700132196'), isFalse);
      expect(isValidOgrn('304500116000050', LegalKind.entrepreneur), isTrue);
      expect(isValidOgrn('304500116000050', LegalKind.company), isFalse);
      expect(isValidKpp('773601001'), isTrue);
      expect(isValidKpp('7736AB001'), isTrue);
      expect(isValidKpp('77360100'), isFalse);
      expect(isValidBik('044525225'), isTrue);
      expect(isValidBik('144525225'), isFalse);
      expect(isValidBankAccount('40702810938000012345', '044525225'), isTrue);
      expect(isValidBankAccount('40702810938000012345', '044525226'), isFalse);
      expect(isValidCorrAccount('30101810400000000225', '044525225'), isTrue);
      expect(isValidCorrAccount('30101810400000000226', '044525225'), isFalse);
    });

    test('нормализация и проверка формы', () {
      final c = normalizeLegal(LegalKind.company, _company);
      expect(validateLegal(LegalKind.company, c), isEmpty);
      expect([c['name'], c['inn'], c['email'], c['kind']], ['ПАО Сбербанк', '7707083893', null, 'COMPANY']);

      final ip = normalizeLegal(LegalKind.entrepreneur, {
        ..._company,
        'name': 'ИП Иванов Иван',
        'inn': '500123456750',
        'kpp': '123',
        'ogrn': '304500116000050',
      });
      expect(validateLegal(LegalKind.entrepreneur, ip), isEmpty);
      expect(ip['kpp'], isNull);

      final bad = normalizeLegal(LegalKind.company, {..._company, 'inn': '1', 'kpp': '', 'bik': '123', 'email': 'x'});
      expect(validateLegal(LegalKind.company, bad), ['inn', 'kpp', 'bik', 'bankAccount', 'corrAccount', 'email']);
    });
  });

  testWidgets('экран реквизитов: ошибки, сохранение компании и возврат к частному лицу', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.reset);
    final puts = <Map>[];
    var deleted = false;
    var state = <String, dynamic>{'accountType': 'PERSON', 'profile': null};
    final client = MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/users/me/legal')) {
        if (req.method == 'PUT') {
          final body = jsonDecode(req.body) as Map;
          puts.add(body);
          state = {
            'accountType': body['kind'],
            'profile': {...body}..remove('kind'),
          };
        } else if (req.method == 'DELETE') {
          deleted = true;
          state = {'accountType': 'PERSON', 'profile': null};
        }
        return _json(state);
      }
      if (p.endsWith('/users/me')) {
        return _json({
          'id': 1,
          'email': 'a@b.ru',
          'role': 'USER',
          'accountType': state['accountType'],
          'legalProfile': state['profile'] == null ? null : {'name': (state['profile'] as Map)['name']},
        });
      }
      return _json([]);
    });
    final session = Session(
      Api(baseUrl: 'https://example.test', client: client),
      storage: _MemoryStorage(),
    );
    await tester.runAsync(session.init);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(
          locale: Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: LegalProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Продаёте как компания'), findsOneWidget);

    await tester.tap(find.text('Компания'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('legal-name')), 'ООО Ромашка');
    await tester.enterText(find.byKey(const ValueKey('legal-inn')), '7707083894');
    await tester.tap(find.text('Сохранить реквизиты'));
    await tester.pumpAndSettle();
    expect(puts, isEmpty);
    expect(find.textContaining('Неверный ИНН'), findsOneWidget);
    expect(find.textContaining('Неверный КПП'), findsOneWidget);

    for (final e in {..._company, 'name': 'ООО Ромашка'}.entries) {
      await tester.enterText(find.byKey(ValueKey('legal-${e.key}')), e.value);
    }
    await tester.tap(find.text('Сохранить реквизиты'));
    await tester.pumpAndSettle();
    expect(puts.single['kind'], 'COMPANY');
    expect(puts.single['inn'], '7707083893');
    expect(puts.single['email'], isNull);
    expect(session.user!.accountType, 'COMPANY');
    expect(session.user!.legalName, 'ООО Ромашка');
    await tester.tap(find.text('Частное лицо'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Перейти на частное лицо'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
    expect(session.user!.accountType, 'PERSON');
  });

  test('модели: тип аккаунта продавца', () {
    final u = ListingUser.fromJson({
      'id': 1,
      'accountType': 'ENTREPRENEUR',
      'legalProfile': {'name': 'ИП Иванов'},
    });
    expect((u.accountType, u.legalName), ('ENTREPRENEUR', 'ИП Иванов'));
    expect(ListingUser.fromJson({'id': 2}).accountType, 'PERSON');
  });
}
