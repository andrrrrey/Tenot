import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/session.dart';
import '../theme.dart';

final _cyrillic = RegExp('[а-яё]', caseSensitive: false);

/// На какой язык переводить: в EN-интерфейсе — на английский; в RU — русский текст на английский,
/// а нерусский (например, английский) — на русский. Логика совпадает с сайтом.
String translationTarget(String text, String locale) {
  if (locale == 'en') return 'en';
  return _cyrillic.hasMatch(text) ? 'en' : 'ru';
}

/// Блок «Описание» с кнопкой машинного перевода (п. 2.9). Кнопка скрыта, если переводчик выключен.
class TranslatableDescription extends StatefulWidget {
  const TranslatableDescription({super.key, required this.listing});
  final Listing listing;

  @override
  State<TranslatableDescription> createState() => _TranslatableDescriptionState();
}

class _TranslatableDescriptionState extends State<TranslatableDescription> {
  bool _enabled = false;
  bool _shown = false;
  bool _loading = false;
  bool _error = false;
  ListingTranslation? _tr;

  @override
  void initState() {
    super.initState();
    context.read<Session>().api.translationEnabled().then((v) {
      if (mounted) setState(() => _enabled = v);
    });
  }

  String get _target {
    final l = widget.listing;
    return translationTarget('${l.title}\n${l.description}', Localizations.localeOf(context).languageCode);
  }

  Future<void> _toggle() async {
    if (_shown) {
      setState(() => _shown = false);
      return;
    }
    final target = _target;
    if (_tr != null && _tr!.lang == target) {
      setState(() => _shown = true);
      return;
    }
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final tr = await context.read<Session>().api.listingTranslation(widget.listing.id, target);
      if (!mounted) return;
      setState(() {
        _tr = tr;
        _shown = true;
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final l = widget.listing;
    final tr = _shown ? _tr : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(t.description, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
        if (_enabled)
          TextButton.icon(
            key: const ValueKey('translate-button'),
            onPressed: _loading ? null : _toggle,
            icon: _loading
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.translate_rounded, size: 18),
            label: Text(_loading
                ? t.translateLoading
                : _shown
                ? t.translateShowOriginal
                : _target == 'en'
                ? t.translateToEnglish
                : t.translateToRussian),
          ),
      ]),
      if (_error) Text(t.translateError, style: const TextStyle(color: Colors.red, fontSize: 12.5)),
      const SizedBox(height: 8),
      if (tr != null) ...[
        Text(t.translateMachineNote, style: T.mutedText.copyWith(fontSize: 12)),
        const SizedBox(height: 4),
        if (tr.title.isNotEmpty && tr.title != l.title)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(tr.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
      ],
      Text(tr?.description ?? l.description, style: const TextStyle(fontSize: 14, height: 1.6)),
    ]);
  }
}
