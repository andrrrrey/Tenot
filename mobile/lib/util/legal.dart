/// Проверка реквизитов компании / ИП с контрольными суммами — копия
/// backend/api/src/users/legal/legal-validators.ts и frontend/lib/legal.ts, меняйте синхронно.
library;

enum LegalKind { company, entrepreneur }

extension LegalKindApi on LegalKind {
  String get api => this == LegalKind.company ? 'COMPANY' : 'ENTREPRENEUR';
}

/// Поля реквизитов; имя = ключ в API и код ошибки.
const legalFields = [
  'name',
  'inn',
  'kpp',
  'ogrn',
  'legalAddress',
  'bankName',
  'bik',
  'bankAccount',
  'corrAccount',
  'email',
];

bool _digits(String s, int n) => RegExp('^\\d{$n}\$').hasMatch(s);

int _weighted(String s, List<int> weights) {
  var sum = 0;
  for (var i = 0; i < weights.length; i++) {
    sum += weights[i] * int.parse(s[i]);
  }
  return sum;
}

/// ИНН: 10 цифр у компании, 12 — у ИП.
bool isValidInn(String inn, [LegalKind? kind]) {
  if (_digits(inn, 10)) {
    if (kind == LegalKind.entrepreneur) return false;
    return (_weighted(inn, [2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10 == int.parse(inn[9]);
  }
  if (_digits(inn, 12)) {
    if (kind == LegalKind.company) return false;
    final n11 = (_weighted(inn, [7, 2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10;
    final n12 = (_weighted(inn, [3, 7, 2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10;
    return n11 == int.parse(inn[10]) && n12 == int.parse(inn[11]);
  }
  return false;
}

/// ОГРН (13 цифр, компания) или ОГРНИП (15 цифр, ИП).
bool isValidOgrn(String ogrn, [LegalKind? kind]) {
  if (_digits(ogrn, 13) && kind != LegalKind.entrepreneur) {
    return (BigInt.parse(ogrn.substring(0, 12)) % BigInt.from(11) % BigInt.from(10)).toInt() == int.parse(ogrn[12]);
  }
  if (_digits(ogrn, 15) && kind != LegalKind.company) {
    return (BigInt.parse(ogrn.substring(0, 14)) % BigInt.from(13) % BigInt.from(10)).toInt() == int.parse(ogrn[14]);
  }
  return false;
}

bool isValidKpp(String kpp) => RegExp(r'^\d{4}[\dA-Z]{2}\d{3}$').hasMatch(kpp);

bool isValidBik(String bik) => _digits(bik, 9) && bik.startsWith('04');

final _accountWeights = List.generate(23, (i) => const [7, 1, 3][i % 3]);

bool isValidBankAccount(String account, String bik) {
  if (!_digits(account, 20) || !isValidBik(bik)) return false;
  return _weighted(bik.substring(6) + account, _accountWeights) % 10 == 0;
}

bool isValidCorrAccount(String account, String bik) {
  if (!_digits(account, 20) || !account.startsWith('301') || !isValidBik(bik)) return false;
  return _weighted('0${bik.substring(4, 6)}$account', _accountWeights) % 10 == 0;
}

/// Убирает пробелы в числовых полях и лишние пробелы в текстовых (как normalizeLegal на сервере).
Map<String, String?> normalizeLegal(LegalKind kind, Map<String, String> v) {
  String num(String? s) => (s ?? '').replaceAll(RegExp(r'\s+'), '');
  String text(String? s) => (s ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  final email = text(v['email']);
  return {
    'kind': kind.api,
    'name': text(v['name']),
    'inn': num(v['inn']),
    'kpp': kind == LegalKind.company ? num(v['kpp']).toUpperCase() : null,
    'ogrn': num(v['ogrn']),
    'legalAddress': text(v['legalAddress']),
    'bankName': text(v['bankName']),
    'bik': num(v['bik']),
    'bankAccount': num(v['bankAccount']),
    'corrAccount': num(v['corrAccount']),
    'email': email.isEmpty ? null : email,
  };
}

/// Поля с ошибками (пусто — всё верно). Вход — результат normalizeLegal.
List<String> validateLegal(LegalKind kind, Map<String, String?> v) {
  String s(String k) => v[k] ?? '';
  final bad = <String>[];
  if (s('name').length < 2 || s('name').length > 300) bad.add('name');
  if (!isValidInn(s('inn'), kind)) bad.add('inn');
  if (kind == LegalKind.company && !isValidKpp(s('kpp'))) bad.add('kpp');
  if (!isValidOgrn(s('ogrn'), kind)) bad.add('ogrn');
  if (s('legalAddress').length < 5 || s('legalAddress').length > 500) bad.add('legalAddress');
  if (s('bankName').length < 2 || s('bankName').length > 200) bad.add('bankName');
  if (!isValidBik(s('bik'))) bad.add('bik');
  if (!isValidBankAccount(s('bankAccount'), s('bik'))) bad.add('bankAccount');
  if (!isValidCorrAccount(s('corrAccount'), s('bik'))) bad.add('corrAccount');
  final email = v['email'];
  if (email != null && (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) || email.length > 200)) bad.add('email');
  return bad;
}
