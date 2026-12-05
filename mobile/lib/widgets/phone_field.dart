import 'package:flutter/services.dart';

/// Только российские номера: код +7 и ровно 10 цифр после него (как PhoneInput на сайте).
const ruPhoneDigits = 10;
const ruPhoneHint = '+7 (900) 000-00-00';

/// 10 цифр номера без кода страны из любой записи (+7…, 8…, с пробелами и скобками).
String nationalDigits(String? value) {
  final raw = (value ?? '').trim();
  String digits;
  if (raw.startsWith('+7')) {
    digits = raw.substring(2).replaceAll(RegExp(r'\D'), '');
  } else {
    digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > ruPhoneDigits && RegExp(r'^[78]').hasMatch(digits)) digits = digits.substring(1);
  }
  return digits.length > ruPhoneDigits ? digits.substring(0, ruPhoneDigits) : digits;
}

/// «9001234567» → «+7 (900) 123-45-67», по мере ввода.
String maskRuPhone(String d) {
  if (d.isEmpty) return '';
  String part(int a, int b) => d.substring(a, d.length < b ? d.length : b);
  final out = StringBuffer('+7 (${part(0, 3)}');
  if (d.length >= 3) out.write(')');
  if (d.length > 3) out.write(' ${part(3, 6)}');
  if (d.length > 6) out.write('-${part(6, 8)}');
  if (d.length > 8) out.write('-${part(8, 10)}');
  return out.toString();
}

/// Номер из поля в виде для API: +7XXXXXXXXXX (неполный — с меньшим числом цифр), пусто — если цифр нет.
String toCanonicalPhone(String text) {
  final d = nationalDigits(text);
  return d.isEmpty ? '' : '+7$d';
}

bool isCompleteRuPhone(String text) => nationalDigits(text).length == ruPhoneDigits;

/// Маска «+7 (XXX) XXX-XX-XX» для TextField: другие коды стран ввести нельзя.
class RuPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final prev = nationalDigits(oldValue.text);
    // Префикс «+7» — часть маски, а не цифры номера
    final rest = raw.contains('+7') ? raw.replaceFirst('+7', '') : raw;
    var digits = rest.replaceAll(RegExp(r'\D'), '');
    if (digits.length > ruPhoneDigits && RegExp(r'^[78]').hasMatch(digits)) digits = digits.substring(1);
    if (digits.length > ruPhoneDigits) digits = digits.substring(0, ruPhoneDigits);
    // Стёрли символ маски (скобку, дефис, пробел) — стираем и предыдущую цифру
    if (digits == prev && raw.length < oldValue.text.length && digits.isNotEmpty) {
      digits = digits.substring(0, digits.length - 1);
    }
    final text = maskRuPhone(digits);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Номер для показа: российский — в маске «+7 (XXX) XXX-XX-XX», иной — как есть.
String formatPhone(String phone) {
  final d = nationalDigits(phone);
  return d.length == ruPhoneDigits ? maskRuPhone(d) : phone;
}
