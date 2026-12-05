import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../api/api.dart';
import '../app_keys.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

Future<bool>? _pending;

/// Анти-парсинг (п. 2.15): API ответил 429 CAPTCHA_REQUIRED — показываем капчу.
/// Несколько одновременных запросов ждут одну и ту же капчу. true — пройдена.
Future<bool> showCaptcha(Api api, String provider, String siteKey) {
  return _pending ??= _show(api, provider, siteKey).whenComplete(() => _pending = null);
}

Future<bool> _show(Api api, String provider, String siteKey) async {
  final nav = appNavigatorKey.currentState;
  if (nav == null) return false;
  final result = await nav.push<bool>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => CaptchaScreen(api: api, provider: provider, siteKey: siteKey),
  ));
  return result ?? false;
}

/// Экран с виджетом Yandex SmartCaptcha. Нативной библиотеки SmartCaptcha для Flutter нет,
/// поэтому виджет открывается в WebView со страницы сайта /captcha-mobile.html, которая
/// передаёт токен в приложение через JavaScript-канал TenotCaptcha.
class CaptchaScreen extends StatefulWidget {
  const CaptchaScreen({super.key, required this.api, required this.provider, required this.siteKey});
  final Api api;
  final String provider;
  final String siteKey;

  @override
  State<CaptchaScreen> createState() => _CaptchaScreenState();
}

class _CaptchaScreenState extends State<CaptchaScreen> {
  WebViewController? _web;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.provider == 'yandex' && widget.siteKey.isNotEmpty) {
      final url = Uri.parse('${widget.api.baseUrl}/captcha-mobile.html').replace(queryParameters: {
        'sitekey': widget.siteKey,
        'hl': widget.api.locale,
      });
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel('TenotCaptcha', onMessageReceived: (m) => _submit(m.message))
        ..setNavigationDelegate(NavigationDelegate(
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? true) setState(() => _error = context.l10n.captchaLoadError);
          },
        ))
        ..loadRequest(url);
    }
  }

  Future<void> _submit(String token) async {
    if (_busy || token.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.verifyCaptcha(token);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.l10n.captchaFailed;
      });
      // Новая попытка — виджет нужно показать заново
      _web?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.captchaTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l10n.captchaText, style: T.mutedText),
            const SizedBox(height: 16),
            if (_web != null)
              Expanded(child: WebViewWidget(controller: _web!))
            else
              FilledButton(
                onPressed: _busy ? null : () => _submit('fake'),
                child: Text(l10n.captchaFakeButton),
              ),
            if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
              ),
          ]),
        ),
      ),
    );
  }
}
