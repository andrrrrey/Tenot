import 'dart:math' as math;

import 'orientation_tracker.dart';

/// Режим съёмки салона.
enum InteriorMode {
  /// Один ряд по горизонту: 12 снимков через 30°. Потолок и пол остаются тёмными.
  quick,

  /// Три ряда: вверх 45° (8), горизонт (12), вниз 45° (8) — почти полная сфера.
  full,
}

/// Точка-цель: куда навести камеру для очередного снимка.
class ShotTarget {
  const ShotTarget(this.yaw, this.pitch, [this.step]);
  final double yaw;
  final double pitch;

  /// Шаг пошаговой съёмки салона авто (null — съёмка комнаты/свободный порядок).
  final CarStep? step;
}

/// Шаги съёмки салона автомобиля — в этом же порядке их проходит и просмотр.
///
/// Съёмка из одной точки: телефон через открытую водительскую дверь держат над центром
/// переднего ряда (между сиденьями, на уровне подголовников) и только поворачивают.
/// Ноль по горизонтали — прямо вперёд, на центр лобового стекла (в момент «Начать»).
enum CarStep { driverSeat, dashboard, gearbox, windshield, roof, around }

/// Где руль: от этого зависит, в какую сторону смотреть на водительское сиденье и приборы.
enum WheelSide { left, right }

/// Направления шагов при руле слева (yaw, pitch). Для правого руля yaw зеркалится.
const Map<CarStep, (double, double)> _carStepDirs = {
  CarStep.driverSeat: (-65, -40),
  CarStep.dashboard: (-30, -12),
  CarStep.gearbox: (0, -50),
  CarStep.windshield: (0, 15),
};

/// Переход от лобового стекла на крышу — несколько точек с растущим наклоном.
const List<double> _roofPitches = [45, 75];

/// Точки-цели пошаговой съёмки салона авто: сиденье → приборы → КПП → лобовое стекло →
/// крыша → круговая панорама (один ряд для [InteriorMode.quick], три — для [InteriorMode.full]).
List<ShotTarget> carTargets(InteriorMode mode, {WheelSide wheel = WheelSide.left}) {
  final sign = wheel == WheelSide.left ? 1.0 : -1.0;
  ShotTarget dir(CarStep s) {
    final (yaw, pitch) = _carStepDirs[s]!;
    return ShotTarget(wrap180(yaw * sign), pitch, s);
  }

  return [
    dir(CarStep.driverSeat),
    dir(CarStep.dashboard),
    dir(CarStep.gearbox),
    dir(CarStep.windshield),
    for (final p in _roofPitches) ShotTarget(0, p, CarStep.roof),
    for (final t in interiorTargets(mode)) ShotTarget(t.yaw, t.pitch, CarStep.around),
  ];
}

/// Шаг, который сейчас снимается: шаг первой неснятой цели (null — всё снято).
CarStep? currentStep(List<ShotTarget> targets, Set<int> done) {
  for (var i = 0; i < targets.length; i++) {
    if (!done.contains(i)) return targets[i].step;
  }
  return null;
}

/// Следующая цель с учётом порядка шагов: шаги до кругового обзора идут строго по порядку,
/// а внутри кругового обзора (и без шагов вообще) — ближайшая неснятая точка.
int? nextTarget(CameraPose pose, List<ShotTarget> targets, Set<int> done) {
  final first = [for (var i = 0; i < targets.length; i++) i].where((i) => !done.contains(i)).firstOrNull;
  if (first == null) return null;
  final step = targets[first].step;
  if (step != null && step != CarStep.around) return first;
  return nearestTarget(pose, targets, {
    ...done,
    for (var i = 0; i < targets.length; i++)
      if (targets[i].step != step) i,
  });
}

/// Направление шага в готовой панораме: средний угол снимков этого шага.
/// [shots] — пары (шаг, yaw, pitch). Для кругового обзора — первая точка (вперёд).
List<GuideStep> buildGuide(Iterable<(CarStep?, double, double)> shots) {
  final result = <GuideStep>[];
  for (final step in CarStep.values) {
    final own = shots.where((s) => s.$1 == step).toList();
    if (own.isEmpty) continue;
    if (step == CarStep.around) {
      result.add(const GuideStep(CarStep.around, 0, 0));
      continue;
    }
    // Средний yaw — через векторы, чтобы не ломаться на ±180°.
    var x = 0.0, y = 0.0, pitch = 0.0;
    for (final s in own) {
      x += math.cos(s.$2 * math.pi / 180);
      y += math.sin(s.$2 * math.pi / 180);
      pitch += s.$3;
    }
    // Для крыши — самая верхняя точка, а не середина перехода.
    final p = step == CarStep.roof ? own.map((s) => s.$3).reduce(math.max) : pitch / own.length;
    result.add(GuideStep(step, math.atan2(y, x) * 180 / math.pi, p));
  }
  return result;
}

/// Шаг экскурсии по панораме салона: куда повернуть камеру просмотра.
class GuideStep {
  const GuideStep(this.step, this.yaw, this.pitch);
  final CarStep step;
  final double yaw;
  final double pitch;

  Map<String, Object> toJson() => {'step': step.name, 'yaw': _r(yaw), 'pitch': _r(pitch)};

  static double _r(double v) => (v * 10).roundToDouble() / 10;

  static GuideStep? fromJson(Object? j) {
    if (j is! Map) return null;
    final step = CarStep.values.where((s) => s.name == j['step']).firstOrNull;
    final yaw = j['yaw'], pitch = j['pitch'];
    if (step == null || yaw is! num || pitch is! num) return null;
    return GuideStep(step, yaw.toDouble(), pitch.toDouble());
  }

  /// Экскурсия по умолчанию — для панорам, снятых до пошаговой съёмки (руль слева, старт «вперёд»).
  static List<GuideStep> get defaults => [
        for (final e in _carStepDirs.entries) GuideStep(e.key, e.value.$1, e.value.$2),
        GuideStep(CarStep.roof, 0, _roofPitches.last),
        const GuideStep(CarStep.around, 0, 0),
      ];
}

/// Точки-цели для режима. Порядок — удобный для съёмки: сначала горизонт по кругу,
/// затем верхний и нижний ряды.
List<ShotTarget> interiorTargets(InteriorMode mode) {
  final ring = [for (var i = 0; i < 12; i++) ShotTarget(wrap180(i * 30.0), 0)];
  if (mode == InteriorMode.quick) return ring;
  return [
    ...ring,
    for (var i = 0; i < 8; i++) ShotTarget(wrap180(i * 45.0 + 22.5), 45),
    for (var i = 0; i < 8; i++) ShotTarget(wrap180(i * 45.0), -45),
  ];
}

/// Отклонение камеры от цели в градусах «по экрану»: по горизонтали с поправкой на наклон
/// (у верхнего/нижнего ряда один и тот же поворот выглядит короче), по вертикали — разница наклона.
({double dx, double dy}) offsetToTarget(CameraPose pose, ShotTarget t) {
  final dYaw = wrap180(t.yaw - pose.yaw);
  final dx = dYaw * math.cos((t.pitch + pose.pitch) / 2 * math.pi / 180);
  final dy = t.pitch - pose.pitch;
  return (dx: dx, dy: dy);
}

/// Ближайшая ещё не снятая цель (или null, если всё снято).
int? nearestTarget(CameraPose pose, List<ShotTarget> targets, Set<int> done) {
  int? best;
  var bestDist = double.infinity;
  for (var i = 0; i < targets.length; i++) {
    if (done.contains(i)) continue;
    final o = offsetToTarget(pose, targets[i]);
    final d = o.dx * o.dx + o.dy * o.dy;
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

/// Прицел «на точке»: попадание в пределах [tolerance] градусов.
bool isAimed(CameraPose pose, ShotTarget t, {double tolerance = 4}) {
  final o = offsetToTarget(pose, t);
  return o.dx.abs() <= tolerance && o.dy.abs() <= tolerance;
}
