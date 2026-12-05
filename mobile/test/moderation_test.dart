import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tenot/api/api.dart';
import 'package:tenot/api/models.dart';

/// Ответ JSON в UTF-8 (http.Response(String) принимает только Latin-1).
http.Response _json(Object body, int status, http.BaseRequest req) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, request: req, headers: {'content-type': 'application/json'});

/// п. 2.14–2.15: черный список (ACCOUNT_BLOCKED), «Проверенный продавец», капча при лимите карточек.
void main() {
  test('403 ACCOUNT_BLOCKED: колбэк блокировки и текст с причиной', () async {
    final client = MockClient((req) async => _json(
          {'statusCode': 403, 'code': 'ACCOUNT_BLOCKED', 'message': 'Аккаунт заблокирован', 'reason': 'Спам'},
          403,
          req,
        ));
    String? blockedReason;
    var unauthorized = false;
    final api = Api(baseUrl: 'https://tenot.ru', client: client)
      ..token = 'tok'
      ..onBlocked = ((r) => blockedReason = r)
      ..onUnauthorized = (() => unauthorized = true);
    await expectLater(
      api.me(),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'ACCOUNT_BLOCKED')
          .having((e) => e.message, 'message', contains('Причина: Спам'))),
    );
    expect(blockedReason, 'Спам');
    expect(unauthorized, isFalse);
  });

  test('вход с заблокированного номера: понятное сообщение без колбэка (токена нет)', () async {
    final client = MockClient((req) async => http.Response(
        jsonEncode({'statusCode': 403, 'code': 'ACCOUNT_BLOCKED', 'reason': null}), 403,
        request: req));
    var called = false;
    final api = Api(baseUrl: 'https://tenot.ru', client: client)..onBlocked = ((_) => called = true);
    await expectLater(
      api.requestPhoneCode('+79001112233'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Ваш аккаунт заблокирован администрацией.')),
    );
    expect(called, isFalse);
  });

  test('429 CAPTCHA_REQUIRED: капча, затем запрос повторяется', () async {
    var calls = 0;
    final paths = <String>[];
    final client = MockClient((req) async {
      paths.add(req.url.path);
      if (req.url.path.endsWith('/captcha/verify')) {
        return http.Response(jsonEncode({'ok': true}), 200, request: req);
      }
      calls++;
      if (calls == 1) {
        return http.Response(
            jsonEncode({'statusCode': 429, 'code': 'CAPTCHA_REQUIRED', 'provider': 'yandex', 'siteKey': 'ysc1_key'}), 429,
            request: req);
      }
      return _json({
        'id': 7, 'title': 'Тест', 'description': '', 'price': 1, 'images': [],
        'user': {'id': 1, 'name': 'Продавец', 'isVerifiedSeller': true},
      }, 200, req);
    });
    String? shownKey;
    late Api api;
    api = Api(baseUrl: 'https://tenot.ru', client: client)
      ..onCaptcha = (provider, siteKey) async {
        shownKey = siteKey;
        await api.verifyCaptcha('token-from-widget');
        return true;
      };
    final listing = await api.listing(7);
    expect(shownKey, 'ysc1_key');
    expect(listing.user?.isVerifiedSeller, isTrue);
    expect(paths, ['/api/proxy/listings/7', '/api/proxy/captcha/verify', '/api/proxy/listings/7']);
  });

  test('капча не пройдена — ошибка 429 без повтора', () async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      return http.Response(jsonEncode({'statusCode': 429, 'code': 'CAPTCHA_REQUIRED', 'provider': 'yandex', 'siteKey': 'k'}),
          429,
          request: req);
    });
    final api = Api(baseUrl: 'https://tenot.ru', client: client)..onCaptcha = ((_, _) async => false);
    await expectLater(api.listing(7), throwsA(isA<ApiException>().having((e) => e.status, 'status', 429)));
    expect(calls, 1);
  });

  test('ListingUser без поля isVerifiedSeller — не проверенный', () {
    expect(ListingUser.fromJson({'id': 1}).isVerifiedSeller, isFalse);
  });
}
