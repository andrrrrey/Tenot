import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'interior_plan.dart';
import 'orientation_tracker.dart';
import '../../l10n/l10n.dart';

/// Снимок салона с углами камеры в момент съёмки.
class InteriorShot {
  const InteriorShot(this.path, this.pose, [this.step]);
  final String path;
  final CameraPose pose;

  /// Шаг пошаговой съёмки салона авто (null — съёмка комнаты тура).
  final CarStep? step;
}

/// Название и подсказка шага съёмки салона.
extension CarStepText on CarStep {
  String title(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      CarStep.driverSeat => l.carStepDriverSeat,
      CarStep.dashboard => l.carStepDashboard,
      CarStep.gearbox => l.carStepGearbox,
      CarStep.windshield => l.carStepWindshield,
      CarStep.roof => l.carStepRoof,
      CarStep.around => l.carStepAround,
    };
  }

  String hint(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      CarStep.driverSeat => l.carStepDriverSeatHint,
      CarStep.dashboard => l.carStepDashboardHint,
      CarStep.gearbox => l.carStepGearboxHint,
      CarStep.windshield => l.carStepWindshieldHint,
      CarStep.roof => l.carStepRoofHint,
      CarStep.around => l.carStepAroundHint,
    };
  }

  IconData get icon => switch (this) {
        CarStep.driverSeat => Icons.event_seat_outlined,
        CarStep.dashboard => Icons.speed,
        CarStep.gearbox => Icons.settings_input_component_outlined,
        CarStep.windshield => Icons.panorama_wide_angle_outlined,
        CarStep.roof => Icons.arrow_upward,
        CarStep.around => Icons.threesixty,
      };
}

/// «Умная камера» для панорамы салона: точки-цели на сфере вокруг пользователя,
/// автоснимок, когда прицел на точке и телефон неподвижен.
///
/// Возвращает через `Navigator.pop` снимки в порядке съёмки или `null`.
class InteriorCaptureScreen extends StatefulWidget {
  const InteriorCaptureScreen({super.key, this.roomName});

  /// Съёмка комнаты 360°-тура (недвижимость) — другие заголовок и подсказка.
  final String? roomName;

  @override
  State<InteriorCaptureScreen> createState() => _InteriorCaptureScreenState();
}

class _InteriorCaptureScreenState extends State<InteriorCaptureScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  String? _cameraError;

  final OrientationTracker _tracker = OrientationTracker();
  InteriorMode _mode = InteriorMode.quick;
  WheelSide _wheel = WheelSide.left;
  late List<ShotTarget> _targets = _buildTargets();
  CarStep? _lastStep;

  /// Салон авто — пошаговая съёмка; комната тура — свободный порядок, как раньше.
  bool get _isCar => widget.roomName == null;

  List<ShotTarget> _buildTargets() => _isCar ? carTargets(_mode, wheel: _wheel) : interiorTargets(_mode);

  bool _running = false;
  bool _paused = false; // открыта инструкция — автоснимок не срабатывает
  bool _busy = false;
  final Map<int, InteriorShot> _shots = {}; // индекс цели → снимок
  final List<int> _order = []; // порядок съёмки (для «переснять последний»)
  DateTime? _aimedSince;
  int _lastUiUpdateMs = 0;

  /// Сколько градусов помещается по ширине экрана (основная камера в портрете ≈ 50°).
  static const _viewDeg = 50.0;
  static const _maxRoll = 12.0;
  static const _stillSpeed = 0.15; // рад/с — «телефон неподвижен»
  static const _hold = Duration(milliseconds: 300);

  CameraPose get _pose => _tracker.pose;
  int? get _current => nextTarget(_pose, _targets, _shots.keys.toSet());
  CarStep? get _step => _isCar ? currentStep(_targets, _shots.keys.toSet()) : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Портрет: по вертикали в кадр помещается больше — меньше рядов снимков.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _initCamera();
    _tracker.onUpdate = _onSensors;
    _tracker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tracker.dispose();
    _camera?.dispose();
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = _camera;
    if (cam == null || !cam.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      setState(() => _running = false);
      cam.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      // 1080p: деталей достаточно для склейки, снимок ~1 МБ.
      final cam = CameraController(back, ResolutionPreset.veryHigh,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await cam.initialize();
      await cam.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) {
        await cam.dispose();
        return;
      }
      setState(() {
        _camera = cam;
        _cameraError = null;
      });
    } on CameraException catch (e) {
      setState(() => _cameraError = e.code == 'CameraAccessDenied'
          ? context.l10n.cameraDenied
          : context.l10n.cameraOpenFailed);
    } catch (_) {
      setState(() => _cameraError = context.l10n.cameraUnavailable);
    }
  }

  // ── Датчики и автоснимок ─────────────────────────────────────────────────

  void _onSensors() {
    if (_running && !_paused && !_busy) {
      final i = _current;
      final pose = _pose;
      final ready = i != null &&
          isAimed(pose, _targets[i]) &&
          _tracker.totalSpeed < _stillSpeed &&
          pose.roll.abs() < _maxRoll;
      if (ready) {
        _aimedSince ??= DateTime.now();
        if (DateTime.now().difference(_aimedSince!) >= _hold) _shoot(i);
      } else {
        _aimedSince = null;
      }
    }
    // Перерисовка ~30 раз в секунду — датчики шлют чаще.
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastUiUpdateMs > 33 && mounted) {
      _lastUiUpdateMs = now;
      setState(() {});
    }
  }

  Future<void> _shoot(int target) async {
    final cam = _camera;
    if (_busy || cam == null || !cam.value.isInitialized) return;
    _busy = true;
    _aimedSince = null;
    final pose = _pose; // углы — в момент спуска
    try {
      final file = await cam.takePicture();
      if (_shots.isEmpty) {
        // Одинаковая яркость и фокус на всех снимках — иначе на склейке видны полосы.
        try {
          await cam.setExposureMode(ExposureMode.locked);
          await cam.setFocusMode(FocusMode.locked);
        } catch (_) {
          // не все устройства поддерживают блокировку
        }
      }
      _shots[target] = InteriorShot(file.path, pose, _targets[target].step);
      _order.add(target);
      final step = _step;
      if (step != null && step != _lastStep) {
        // Новый шаг — заметный отклик, чтобы пользователь посмотрел на подсказку.
        _lastStep = step;
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
      if (_shots.length == _targets.length) _finish();
    } catch (_) {
      // не получилось — попробуем снова, когда прицел снова встанет на точку
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  void _start() {
    HapticFeedback.mediumImpact();
    _tracker.resetYaw(); // направление «вперёд» — где телефон смотрит сейчас
    setState(() {
      _shots.clear();
      _order.clear();
      _lastStep = _step;
      _running = true;
    });
  }

  void _retakeLast() {
    if (_order.isEmpty) return;
    setState(() {
      _shots.remove(_order.removeLast());
      _lastStep = _step;
    });
  }

  void _finish() {
    _running = false;
    HapticFeedback.heavyImpact();
    _camera?.setExposureMode(ExposureMode.auto).catchError((_) {});
    _camera?.setFocusMode(FocusMode.auto).catchError((_) {});
    if (mounted) Navigator.of(context).pop([for (final i in _order) _shots[i]!]);
  }

  String get _tip {
    final pose = _pose;
    final i = _current;
    if (i == null) return context.l10n.done;
    if (pose.roll.abs() >= _maxRoll) return context.l10n.dontTilt;
    if (isAimed(pose, _targets[i])) {
      return _tracker.totalSpeed >= _stillSpeed ? context.l10n.holdStill : context.l10n.shooting;
    }
    if (_tracker.verticalSpeed > 0.8) return context.l10n.slower;
    final left = _targets.length - _shots.length;
    return context.l10n.aimAtDot(left);
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cam = _camera;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (cam != null && cam.value.isInitialized)
            Center(child: CameraPreview(cam))
          else
            Center(
              child: _cameraError != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_cameraError!,
                          textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                    )
                  : const CircularProgressIndicator(color: Colors.white),
            ),
          if (cam != null && _running)
            IgnorePointer(
              child: CustomPaint(
                painter: _TargetsPainter(
                  pose: _pose,
                  targets: _targets,
                  done: _shots.keys.toSet(),
                  current: _current,
                  step: _step,
                  viewDeg: _viewDeg,
                ),
              ),
            ),
          SafeArea(
            child: Stack(children: [
              Positioned(
                top: 8,
                left: 8,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ),
              if (_running)
                Positioned(
                  top: 64,
                  left: 16,
                  right: 16,
                  child: Column(children: [
                    if (_step != null) ...[_stepCard(_step!), const SizedBox(height: 8)],
                    Center(child: _Banner(_tip, warn: _pose.roll.abs() >= _maxRoll)),
                  ]),
                ),
              if (_running && _isCar)
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    tooltip: context.l10n.carGuideHelp,
                    onPressed: _showGuide,
                    icon: const Icon(Icons.help_outline),
                  ),
                ),
              if (_running)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Row(children: [
                    Text('${_shots.length} / ${_targets.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    if (_order.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: _retakeLast,
                        icon: const Icon(Icons.undo, size: 18),
                        label: Text(context.l10n.reshootLast),
                      ),
                  ]),
                ),
            ]),
          ),
          if (!_running && cam != null) _setupPanel(),
        ],
      ),
    );
  }

  Widget _stepCard(CarStep step) => _stepCardFor(context, step);

  List<Widget> _guide() => carGuide(context);

  /// Инструкция поверх съёмки — по кнопке «?». Съёмка на паузе, пока она открыта.
  Future<void> _showGuide() async {
    _paused = true;
    _aimedSince = null;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(ctx.l10n.carGuideTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ...carGuide(ctx, active: _step),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ctx.l10n.close)),
          ]),
        ),
      ),
    );
    _paused = false;
  }

  Widget _setupPanel() {
    return Container(
      color: const Color(0x99000000),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.roomName ?? context.l10n.carGuideTitle,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (_isCar)
                ..._guide()
              else
                Text(context.l10n.tourRoomCaptureHint, style: const TextStyle(fontSize: 13, height: 1.35)),
              const SizedBox(height: 12),
              if (_isCar) ...[
                SegmentedButton<WheelSide>(
                  segments: [
                    ButtonSegment(value: WheelSide.left, label: Text(context.l10n.wheelLeft)),
                    ButtonSegment(value: WheelSide.right, label: Text(context.l10n.wheelRight)),
                  ],
                  selected: {_wheel},
                  onSelectionChanged: (s) => setState(() {
                    _wheel = s.first;
                    _targets = _buildTargets();
                  }),
                ),
                const SizedBox(height: 8),
              ],
              SegmentedButton<InteriorMode>(
                segments: [
                  ButtonSegment(value: InteriorMode.quick, label: Text(context.l10n.interiorQuick)),
                  ButtonSegment(value: InteriorMode.full, label: Text(context.l10n.interiorFull)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() {
                  _mode = s.first;
                  _targets = _buildTargets();
                }),
              ),
              const SizedBox(height: 8),
              Text(
                _mode == InteriorMode.quick
                    ? context.l10n.interiorQuickHint
                    : context.l10n.interiorFullHint,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.fiber_manual_record),
                label: Text(context.l10n.startShooting),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Карточка текущего шага: «Шаг 3 из 6 · Коробка передач» и что делать.
Widget _stepCardFor(BuildContext context, CarStep step) {
  final n = CarStep.values.indexOf(step) + 1;
  return Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
    decoration: BoxDecoration(color: const Color(0xE6FFFFFF), borderRadius: BorderRadius.circular(16)),
    child: Row(children: [
      CircleAvatar(
        radius: 18,
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
        child: Icon(step.icon, size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('${context.l10n.carStepOf(n, CarStep.values.length)} · ${step.title(context)}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 2),
          Text(step.hint(context), style: const TextStyle(fontSize: 12, height: 1.3, color: Color(0xFF374151))),
        ]),
      ),
    ]),
  );
}

/// Пошаговая инструкция съёмки салона: общий текст и нумерованный список шагов.
List<Widget> carGuide(BuildContext context, {CarStep? active}) => [
      Text(context.l10n.carGuideIntro, style: const TextStyle(fontSize: 13, height: 1.35)),
      const SizedBox(height: 8),
      Text(context.l10n.carGuideStart, style: const TextStyle(fontSize: 13, height: 1.35)),
      const SizedBox(height: 8),
      for (final (i, s) in CarStep.values.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: s == active ? const Color(0xFF22C55E) : const Color(0xFF111827),
              foregroundColor: Colors.white,
              child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 8),
            Icon(s.icon, size: 18, color: const Color(0xFF374151)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(s.title(context),
                  style: TextStyle(fontSize: 13, fontWeight: s == active ? FontWeight.w800 : FontWeight.w600)),
            ),
          ]),
        ),
    ];

/// Точки-цели и прицел поверх камеры.
class _TargetsPainter extends CustomPainter {
  _TargetsPainter({
    required this.pose,
    required this.targets,
    required this.done,
    required this.current,
    required this.viewDeg,
    this.step,
  });

  final CameraPose pose;
  final List<ShotTarget> targets;
  final Set<int> done;
  final int? current;
  final double viewDeg;

  /// Текущий шаг: точки других шагов рисуются бледнее, чтобы не сбивать с порядка.
  final CarStep? step;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final pxPerDeg = size.width / viewDeg;
    // Завал телефона поворачивает всю картинку целей вокруг центра.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-pose.roll * math.pi / 180);

    final white = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final filled = Paint()..color = Colors.white;
    final dim = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final ok = Paint()..color = const Color(0xFF22C55E);

    Offset? currentPos;
    for (var i = 0; i < targets.length; i++) {
      final o = offsetToTarget(pose, targets[i]);
      final p = Offset(o.dx * pxPerDeg, -o.dy * pxPerDeg);
      if (i == current) currentPos = p;
      if (p.dx.abs() > size.width || p.dy.abs() > size.height) continue;
      if (done.contains(i)) {
        canvas.drawCircle(p, 9, ok);
      } else {
        final later = step != null && targets[i].step != step;
        canvas.drawCircle(p, i == current ? 14 : (later ? 6 : 8), i == current ? filled : (later ? dim : white));
      }
    }
    canvas.restore();

    // Прицел
    canvas.drawCircle(c, 26, white);

    // Стрелка к текущей цели, если она за краем экрана
    if (currentPos != null) {
      final rotated = _rotate(currentPos, -pose.roll * math.pi / 180);
      final half = Offset(size.width / 2 - 40, size.height / 2 - 120);
      if (rotated.dx.abs() > half.dx || rotated.dy.abs() > half.dy) {
        final dir = rotated / rotated.distance;
        final tip = c + Offset(dir.dx * math.min(half.dx, 140), dir.dy * math.min(half.dy, 140));
        final arrow = Path()
          ..moveTo(tip.dx + dir.dx * 18, tip.dy + dir.dy * 18)
          ..lineTo(tip.dx - dir.dy * 12, tip.dy + dir.dx * 12)
          ..lineTo(tip.dx + dir.dy * 12, tip.dy - dir.dx * 12)
          ..close();
        canvas.drawPath(arrow, filled);
      }
    }
  }

  static Offset _rotate(Offset p, double a) =>
      Offset(p.dx * math.cos(a) - p.dy * math.sin(a), p.dx * math.sin(a) + p.dy * math.cos(a));

  @override
  bool shouldRepaint(covariant _TargetsPainter old) => true;
}

class _Banner extends StatelessWidget {
  const _Banner(this.text, {this.warn = false});
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: warn ? const Color(0xE6DC2626) : const Color(0xB8111827),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      );
}
