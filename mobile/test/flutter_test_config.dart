import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tenot/l10n/l10n.dart';
import 'package:tenot/widgets/hero_slider.dart';

/// Общая настройка всех виджет-тестов: бесконечная автопрокрутка слайдера
/// на главной не даёт pumpAndSettle завершиться, поэтому в тестах она выключена.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  HeroSlider.autoplay = false;
  // Тесты ищут русские подписи: язык по умолчанию — ru
  L10n.current = lookupAppLocalizations(const Locale('ru'));
  await testMain();
}
