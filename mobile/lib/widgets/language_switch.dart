import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';

/// Переключатель языка интерфейса RU | EN (вкладка «Профиль»). Валюта при этом остаётся в рублях.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final lc = context.watch<LocaleController>();
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'ru', label: Text('Русский')),
        ButtonSegment(value: 'en', label: Text('English')),
      ],
      selected: {lc.code},
      showSelectedIcon: false,
      onSelectionChanged: (s) => lc.setLocale(Locale(s.first)),
    );
  }
}

/// Блок «Настройки» профиля: язык интерфейса (позже — подписки на поиск и реквизиты компании).
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.decoration, this.extra = const []});
  final Decoration decoration;

  /// Дополнительные пункты под переключателем языка (например, реквизиты компании).
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.settings, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.language_rounded, size: 20),
          const SizedBox(width: 8),
          Text(t.languageLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        const LanguageSwitch(),
        ...extra,
      ]),
    );
  }
}
