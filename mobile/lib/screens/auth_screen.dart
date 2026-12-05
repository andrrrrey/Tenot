import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../l10n/l10n.dart';
import '../widgets/phone_field.dart';

/// Отдельный экран входа (открывается, когда гость делает действие, требующее авторизации).
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
          child: AuthForm(onDone: () => Navigator.of(context).pop(true)),
        ),
      );
}

/// Форма входа/регистрации — как app/login и app/register.
class AuthForm extends StatefulWidget {
  const AuthForm({super.key, this.onDone});
  final VoidCallback? onDone;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

enum _AuthMode { phone, email }

class _AuthFormState extends State<AuthForm> {
  _AuthMode _mode = _AuthMode.phone;
  bool _register = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  final _form = GlobalKey<FormState>();

  // Вход по телефону: номер → код из SMS. Аккаунт создаётся при первом входе.
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _password.dispose();
    _password2.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (e.retryAfter != null) _startCooldown(e.retryAfter!);
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (_phone.text.trim().isEmpty) {
      setState(() => _error = context.l10n.enterPhone);
      return;
    }
    if (!isCompleteRuPhone(_phone.text)) {
      setState(() => _error = context.l10n.enterFullPhone);
      return;
    }
    final session = context.read<Session>();
    await _run(() async {
      final retryAfter = await session.requestPhoneCode(toCanonicalPhone(_phone.text));
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _code.clear();
      });
      _startCooldown(retryAfter);
    });
  }

  Future<void> _verifyCode() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = context.l10n.enterSmsCode);
      return;
    }
    final session = context.read<Session>();
    await _run(() async {
      await session.loginByPhone(toCanonicalPhone(_phone.text), _code.text.trim());
      widget.onDone?.call();
    });
  }

  Widget _modeSwitch() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SegmentedButton<_AuthMode>(
          segments: [
            ButtonSegment(value: _AuthMode.phone, label: Text(context.l10n.byPhone)),
            ButtonSegment(value: _AuthMode.email, label: Text(context.l10n.byEmail)),
          ],
          selected: {_mode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() {
            _mode = s.first;
            _error = null;
          }),
        ),
      );

  List<Widget> _phoneFields() => [
        Labeled(
          context.l10n.phone,
          TextFormField(
            controller: _phone,
            enabled: !_codeSent,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [RuPhoneFormatter()],
            decoration: const InputDecoration(hintText: ruPhoneHint),
          ),
        ),
        if (_codeSent) ...[
          Labeled(
            context.l10n.smsCode,
            TextFormField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              decoration: const InputDecoration(hintText: '••••', counterText: ''),
              onFieldSubmitted: (_) => _verifyCode(),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _codeSent = false;
                          _error = null;
                        }),
                child: Text(context.l10n.changeNumber),
              ),
              TextButton(
                onPressed: _busy || _cooldown > 0 ? null : _sendCode,
                child: Text(_cooldown > 0 ? context.l10n.resendIn(_cooldown) : context.l10n.sendAgain),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ];

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = context.read<Session>();
    try {
      if (_register) {
        await session.register(_email.text.trim(), _password.text);
      } else {
        await session.login(_email.text.trim(), _password.text);
      }
      widget.onDone?.call();
    } on ApiException catch (e) {
      setState(() => _error = !_register && e.status == 401 ? context.l10n.wrongEmailOrPassword : e.message);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: T.cardDecoration(radius: T.rXl),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: Logo(size: 28)),
            const SizedBox(height: 16),
            Text(_register ? context.l10n.registration : context.l10n.login, textAlign: TextAlign.center, style: T.h2.copyWith(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              _mode == _AuthMode.phone
                  ? context.l10n.phoneAuthHint
                  : _register
                      ? context.l10n.registerHint
                      : context.l10n.loginHint,
              textAlign: TextAlign.center,
              style: T.mutedText,
            ),
            const SizedBox(height: 20),
            _modeSwitch(),
            if (_mode == _AuthMode.phone) ..._phoneFields() else ...[
            Labeled(
              'Email',
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(hintText: 'you@example.com'),
                validator: (v) => v != null && RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim()) ? null : context.l10n.enterEmail,
              ),
            ),
            Labeled(
              context.l10n.password,
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  hintText: _register ? context.l10n.min6chars : '••••••',
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v ?? '').length >= 6 ? null : context.l10n.min6chars,
              ),
            ),
            if (_register)
              Labeled(
                context.l10n.repeatPassword,
                TextFormField(
                  controller: _password2,
                  obscureText: _obscure,
                  validator: (v) => v == _password.text ? null : context.l10n.passwordsMismatch,
                ),
              ),
            ],
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0x14EF4444),
                  borderRadius: BorderRadius.circular(T.rSm),
                  border: Border.all(color: const Color(0x33EF4444)),
                ),
                child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
              ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : _mode == _AuthMode.email
                      ? _submit
                      : _codeSent
                          ? _verifyCode
                          : _cooldown > 0
                              ? null
                              : _sendCode,
              child: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_mode == _AuthMode.phone
                      ? (_codeSent ? context.l10n.navLogin : (_cooldown > 0 ? context.l10n.getCodeIn(_cooldown) : context.l10n.getCode))
                      : (_register ? context.l10n.signUp : context.l10n.navLogin)),
            ),
            const SizedBox(height: 8),
            if (_mode == _AuthMode.email)
            TextButton(
              onPressed: () => setState(() {
                _register = !_register;
                _error = null;
              }),
              child: Text(_register ? context.l10n.haveAccount : context.l10n.noAccount),
            ),
          ],
        ),
      ),
    );
  }
}
