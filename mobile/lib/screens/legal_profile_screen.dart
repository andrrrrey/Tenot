import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/session.dart';
import '../theme.dart';
import '../util/legal.dart';
import '../widgets/common.dart';

/// Тип аккаунта (частное лицо / компания / ИП) и реквизиты для счетов — как LegalProfileForm на сайте.
class LegalProfileScreen extends StatefulWidget {
  const LegalProfileScreen({super.key});

  @override
  State<LegalProfileScreen> createState() => _LegalProfileScreenState();
}

class _LegalProfileScreenState extends State<LegalProfileScreen> {
  late final Session session = context.read<Session>();
  final _c = {for (final f in legalFields) f: TextEditingController()};
  String _savedType = 'PERSON';
  String _type = 'PERSON';
  bool _loading = true;
  bool _busy = false;
  Object? _loadError;
  List<String> _bad = [];

  LegalKind get _kind => _type == 'ENTREPRENEUR' ? LegalKind.entrepreneur : LegalKind.company;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      _apply(await session.api.legal());
    } catch (e) {
      _loadError = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _apply(LegalState s) {
    _savedType = s.accountType;
    _type = s.accountType;
    for (final f in legalFields) {
      _c[f]!.text = s.profile?[f] ?? '';
    }
  }

  Future<void> _save() async {
    final data = normalizeLegal(_kind, {for (final e in _c.entries) e.key: e.value.text});
    final bad = validateLegal(_kind, data);
    setState(() => _bad = bad);
    if (bad.isNotEmpty) {
      showInfo(context, context.l10n.legalFixErrors);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await session.api.saveLegal(data);
      setState(() => _savedType = r.accountType);
      await session.refreshUser();
      if (mounted) showInfo(context, context.l10n.legalSaved);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toPerson() async {
    final t = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.legalToPersonConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await session.api.deleteLegal();
      setState(() => _apply(r));
      await session.refreshUser();
      if (mounted) showInfo(context, context.l10n.legalSwitchedToPerson);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _label(String f) {
    final t = context.l10n;
    final ip = _kind == LegalKind.entrepreneur;
    return switch (f) {
      'name' => ip ? t.legalFieldNameIp : t.legalFieldName,
      'inn' => t.legalFieldInn,
      'kpp' => t.legalFieldKpp,
      'ogrn' => ip ? t.legalFieldOgrnIp : t.legalFieldOgrn,
      'legalAddress' => t.legalFieldLegalAddress,
      'bankName' => t.legalFieldBankName,
      'bik' => t.legalFieldBik,
      'bankAccount' => t.legalFieldBankAccount,
      'corrAccount' => t.legalFieldCorrAccount,
      _ => t.legalFieldEmail,
    };
  }

  String _error(String f) {
    final t = context.l10n;
    return switch (f) {
      'name' => t.legalErrName,
      'inn' => t.legalErrInn,
      'kpp' => t.legalErrKpp,
      'ogrn' => t.legalErrOgrn,
      'legalAddress' => t.legalErrLegalAddress,
      'bankName' => t.legalErrBankName,
      'bik' => t.legalErrBik,
      'bankAccount' => t.legalErrBankAccount,
      'corrAccount' => t.legalErrCorrAccount,
      _ => t.legalErrEmail,
    };
  }

  static const _numeric = {'inn', 'ogrn', 'bik', 'bankAccount', 'corrAccount'};
  static const _maxLen = {'inn': 12, 'kpp': 9, 'ogrn': 15, 'bik': 9, 'bankAccount': 20, 'corrAccount': 20};

  Widget _field(String f) {
    final numeric = _numeric.contains(f);
    return Labeled(
      '${_label(f)}${f == 'email' ? '' : ' *'}',
      TextField(
        key: ValueKey('legal-$f'),
        controller: _c[f],
        keyboardType: numeric ? TextInputType.number : (f == 'email' ? TextInputType.emailAddress : TextInputType.text),
        textCapitalization: f == 'kpp' ? TextCapitalization.characters : TextCapitalization.none,
        inputFormatters: [
          if (numeric) FilteringTextInputFormatter.digitsOnly,
          if (_maxLen[f] != null) LengthLimitingTextInputFormatter(_maxLen[f]),
        ],
        maxLines: f == 'legalAddress' ? 2 : 1,
        decoration: InputDecoration(errorText: _bad.contains(f) ? _error(f) : null, errorMaxLines: 2),
        onChanged: (_) {
          if (_bad.contains(f)) setState(() => _bad = [..._bad]..remove(f));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(t.legalTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: ErrorBox(error: _loadError!, onRetry: _load),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Text(t.legalAccountType, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'PERSON', label: Text(t.legalTypePerson)),
                    ButtonSegment(value: 'COMPANY', label: Text(t.legalTypeCompany)),
                    ButtonSegment(value: 'ENTREPRENEUR', label: Text(t.legalTypeEntrepreneur)),
                  ],
                  selected: {_type},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() {
                    _type = s.first;
                    _bad = [];
                  }),
                ),
                const SizedBox(height: 14),
                if (_type == 'PERSON') ...[
                  Text(_savedType == 'PERSON' ? t.legalPersonHint : t.legalToPersonHint, style: T.mutedText),
                  if (_savedType != 'PERSON') ...[
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _busy ? null : _toPerson, child: Text(t.legalToPerson)),
                  ],
                ] else ...[
                  Text(t.legalInvoiceHint, style: T.mutedText.copyWith(fontSize: 12.5)),
                  const SizedBox(height: 12),
                  for (final f in legalFields)
                    if (f != 'kpp' || _kind == LegalKind.company) _field(f),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(t.legalSave),
                  ),
                ],
              ],
            ),
    );
  }
}

/// Бейдж «Компания» / «ИП» рядом с именем продавца.
/// Значок «Проверенный продавец» (п. 2.14) — статус выставляет администратор.
class VerifiedSellerBadge extends StatelessWidget {
  const VerifiedSellerBadge({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF15803D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: const Color(0x1F16A34A), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.check, size: 12, color: green),
        const SizedBox(width: 3),
        Text(context.l10n.verifiedSeller,
            style: const TextStyle(color: green, fontSize: 11.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class AccountTypeBadge extends StatelessWidget {
  const AccountTypeBadge(this.accountType, {super.key});
  final String accountType;

  @override
  Widget build(BuildContext context) {
    if (accountType != 'COMPANY' && accountType != 'ENTREPRENEUR') return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: T.brandLight, borderRadius: BorderRadius.circular(999)),
      child: Text(
        accountType == 'COMPANY' ? context.l10n.legalTypeCompany : context.l10n.legalTypeEntrepreneur,
        style: const TextStyle(color: T.brand, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
