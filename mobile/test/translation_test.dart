import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:tenot/api/api.dart';
import 'package:tenot/api/models.dart';
import 'package:tenot/l10n/l10n.dart';
import 'package:tenot/state/session.dart';
import 'package:tenot/widgets/listing_translation.dart';

class _MemoryStorage extends TokenStorage {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String? t) async {}
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

Future<(Session, List<Uri>)> _pump(WidgetTester tester, {required bool enabled, String locale = 'ru', bool fail = false}) async {
  final calls = <Uri>[];
  final client = MockClient((req) async {
    calls.add(req.url);
    if (req.url.path.endsWith('/translation/status')) return _json({'enabled': enabled});
    if (req.url.path.endsWith('/listings/7/translation')) {
      if (fail) return _json({'message': 'Перевод временно недоступен'}, 503);
      final lang = req.url.queryParameters['lang'];
      return _json({'lang': lang, 'sourceLang': 'ru', 'title': 'Cozy house', 'description': 'A good house', 'cached': false});
    }
    return _json({});
  });
  final session = Session(Api(baseUrl: 'https://example.test', client: client), storage: _MemoryStorage());
  final listing = Listing.fromJson({'id': 7, 'title': 'Уютный дом', 'description': 'Хороший дом'});
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: TranslatableDescription(listing: listing)),
    ),
  ));
  await tester.pumpAndSettle();
  return (session, calls);
}

void main() {
  test('язык перевода', () {
    expect(translationTarget('Продаю дом', 'ru'), 'en');
    expect(translationTarget('Selling a house', 'ru'), 'ru');
    expect(translationTarget('Selling a house', 'en'), 'en');
    expect(translationTarget('Продаю дом', 'en'), 'en');
  });

  testWidgets('кнопка скрыта, если переводчик выключен', (tester) async {
    await _pump(tester, enabled: false);
    expect(find.byKey(const ValueKey('translate-button')), findsNothing);
    expect(find.text('Хороший дом'), findsOneWidget);
  });

  testWidgets('перевод и возврат к оригиналу без повторного запроса', (tester) async {
    final (_, calls) = await _pump(tester, enabled: true);
    await tester.tap(find.text('Перевести на английский'));
    await tester.pumpAndSettle();
    expect(find.text('A good house'), findsOneWidget);
    expect(find.text('Cozy house'), findsOneWidget);
    expect(find.text('Машинный перевод'), findsOneWidget);
    expect(calls.where((u) => u.path.endsWith('/translation')).single.queryParameters['lang'], 'en');

    await tester.tap(find.text('Показать оригинал'));
    await tester.pumpAndSettle();
    expect(find.text('Хороший дом'), findsOneWidget);
    await tester.tap(find.text('Перевести на английский'));
    await tester.pumpAndSettle();
    expect(find.text('A good house'), findsOneWidget);
    expect(calls.where((u) => u.path.endsWith('/translation')).length, 1);
  });

  testWidgets('ошибка перевода', (tester) async {
    await _pump(tester, enabled: true, fail: true);
    await tester.tap(find.text('Перевести на английский'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось перевести'), findsOneWidget);
    expect(find.text('Хороший дом'), findsOneWidget);
  });
}
