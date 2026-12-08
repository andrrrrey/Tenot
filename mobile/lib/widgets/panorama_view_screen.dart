import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:panorama_viewer/panorama_viewer.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../screens/capture360/interior_capture_screen.dart' show CarStepText;
import '../screens/capture360/interior_plan.dart';
import '../state/session.dart';
import '../l10n/l10n.dart';

/// Полноэкранный просмотр панорамы 360°: пальцем или поворотом телефона.
/// Без [rooms] — панорама салона объявления; с [rooms] — комнаты тура с переходом между ними.
///
/// Салон открывается на водительском сиденье и сам проводит экскурсию в порядке съёмки:
/// сиденье → приборы → КПП → лобовое стекло → крыша → вращение 360°. Касание её останавливает;
/// шаги можно выбрать и вручную в нижней панели.
class PanoramaViewScreen extends StatefulWidget {
  const PanoramaViewScreen({super.key, required this.listingId, this.rooms, this.initialIndex = 0});
  final int listingId;
  final List<TourRoom>? rooms;
  final int initialIndex;

  @override
  State<PanoramaViewScreen> createState() => _PanoramaViewScreenState();
}

class _PanoramaViewScreenState extends State<PanoramaViewScreen> {
  String? _url;
  bool _error = false;
  bool _sensors = false;
  late int _index = widget.initialIndex;

  /// Шаги экскурсии по салону (null — тур по комнатам).
  List<GuideStep>? _guide;
  int? _guideIndex;
  bool _touring = false;
  Timer? _tourTimer;
  final PanoramaController _pano = PanoramaController();

  static const _stepPause = Duration(milliseconds: 2800);
  static const _spinSpeed = 2.0;

  List<TourRoom>? get _rooms => widget.rooms;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tourTimer?.cancel();
    _pano.dispose();
    super.dispose();
  }

  // ── Экскурсия по салону ──────────────────────────────────────────────────

  void _goStep(int i, {bool fromTour = false}) {
    final g = _guide;
    if (g == null || i < 0 || i >= g.length) return;
    if (!fromTour) _stopTour();
    final step = g[i];
    _pano.setAnimSpeed(0);
    _pano.setView(step.pitch, step.yaw);
    if (step.step == CarStep.around) {
      // Последний шаг — медленный круговой обзор салона.
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted && _guideIndex == i) _pano.setAnimSpeed(_spinSpeed);
      });
    }
    setState(() => _guideIndex = i);
  }

  void _startTour() {
    final g = _guide;
    if (g == null || g.isEmpty) return;
    _tourTimer?.cancel();
    setState(() => _touring = true);
    _goStep(0, fromTour: true);
    _tourTimer = Timer.periodic(_stepPause, (t) {
      final next = (_guideIndex ?? 0) + 1;
      if (!mounted || next >= g.length) {
        t.cancel();
        if (mounted) setState(() => _touring = false); // вращение 360° продолжается
        return;
      }
      _goStep(next, fromTour: true);
    });
  }

  void _stopTour() {
    _tourTimer?.cancel();
    _tourTimer = null;
    _pano.setAnimSpeed(0);
    if (_touring && mounted) setState(() => _touring = false);
  }

  Future<void> _load() async {
    setState(() => _error = false);
    final rooms = _rooms;
    if (rooms != null) {
      final url = context.read<Session>().api.media(rooms[_index].panoramaUrl);
      setState(() {
        _url = url;
        _error = url == null;
      });
      return;
    }
    try {
      final api = context.read<Session>().api;
      final interior = (await api.media360(widget.listingId)).interior;
      final url = api.media(interior?.url);
      if (url == null) throw Exception('no panorama');
      // Старые панорамы без карты шагов — экскурсия по типовым направлениям (руль слева).
      final guide = interior!.guide.isNotEmpty ? interior.guide : GuideStep.defaults;
      if (mounted) {
        setState(() {
          _url = url;
          _guide = guide;
          _guideIndex = 0;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_rooms != null ? _rooms![_index].name : context.l10n.interior360),
        actions: [
          if (_guide != null && !_sensors)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: _touring ? _stopTour : _startTour,
              icon: Icon(_touring ? Icons.stop_circle_outlined : Icons.play_circle_outline),
              label: Text(_touring ? context.l10n.panoramaTourStop : context.l10n.panoramaTour),
            ),
          IconButton(
            tooltip: _sensors ? context.l10n.fingerControl : context.l10n.moveWithPhone,
            onPressed: () {
              _stopTour();
              setState(() => _sensors = !_sensors);
            },
            icon: Icon(_sensors ? Icons.screen_rotation : Icons.touch_app_outlined),
          ),
        ],
      ),
      bottomNavigationBar: (_rooms?.length ?? 0) > 1
          ? _roomBar()
          : (_guide != null && url != null && !_error ? _guideBar() : null),
      body: _error
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(context.l10n.panoramaLoadFailed, style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: _load, child: Text(context.l10n.retry)),
              ]),
            )
          : url == null
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Stack(fit: StackFit.expand, children: [
                  Listener(
                    // Любое касание панорамы — пользователь смотрит сам, экскурсию останавливаем.
                    onPointerDown: (_) => _stopTour(),
                    child: PanoramaViewer(
                      key: ValueKey('$_sensors-$url'),
                      panoramaController: _guide != null ? _pano : null,
                      latitude: _startView?.pitch ?? 0,
                      longitude: _startView?.yaw ?? 0,
                      sensorControl: _sensors ? SensorControl.orientation : SensorControl.none,
                      minZoom: 1,
                      maxZoom: 4,
                      onImageLoad: _guide != null && !_sensors ? _startTour : null,
                      child: Image(
                        image: CachedNetworkImageProvider(url, headers: const {'user-agent': 'TenotApp/1.0 (Flutter)'}),
                      ),
                    ),
                  ),
                  if (_guide != null && _guideIndex != null && !_sensors)
                    Positioned(
                      top: 12,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(child: Center(child: _stepCaption(_guide![_guideIndex!]))),
                    ),
                ]),
    );
  }

  /// Начальный вид салона — первый шаг (водительское сиденье).
  GuideStep? get _startView => _guide?.firstOrNull;

  Widget _stepCaption(GuideStep g) {
    final n = _guide!.indexOf(g) + 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xB8111827), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(g.step.icon, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Text('$n / ${_guide!.length} · ${g.step.title(context)}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  /// Шаги экскурсии: нажатие поворачивает камеру к нужной части салона.
  Widget _guideBar() {
    final g = _guide!;
    return SafeArea(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < g.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  avatar: Icon(g[i].step.icon, size: 18),
                  label: Text(g[i].step.title(context)),
                  selected: i == _guideIndex,
                  onSelected: (_) => _goStep(i),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  void _go(int i) {
    setState(() => _index = (i + _rooms!.length) % _rooms!.length);
    _load();
  }

  Widget _roomBar() {
    final rooms = _rooms!;
    return SafeArea(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        child: Row(children: [
          IconButton(
            tooltip: context.l10n.tourPrev,
            color: Colors.white,
            onPressed: () => _go(_index - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < rooms.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Text(rooms[i].name),
                      selected: i == _index,
                      onSelected: (_) => _go(i),
                    ),
                  ),
              ]),
            ),
          ),
          IconButton(
            tooltip: context.l10n.tourNext,
            color: Colors.white,
            onPressed: () => _go(_index + 1),
            icon: const Icon(Icons.chevron_right),
          ),
        ]),
      ),
    );
  }
}
