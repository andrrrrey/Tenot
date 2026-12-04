import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../theme.dart';
import '../l10n/l10n.dart';

/// Выбирает фото из галереи и открывает редактор аватара.
/// Возвращает путь к готовому квадратному PNG или null, если пользователь передумал.
Future<String?> pickAndEditAvatar(BuildContext context) async {
  final file = await pickAvatarSource();
  if (file == null || !context.mounted) return null;
  return Navigator.of(context).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => AvatarEditorScreen(path: file)),
  );
}

Future<String?> pickAvatarSource() async {
  final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048, imageQuality: 95);
  return f?.path;
}

/// Доля короткой стороны области просмотра, которую занимает круг.
const _circleRatio = 0.86;
const _minZoom = 1.0;
const _maxZoom = 5.0;
const _outputSize = 640;

/// Редактор аватара как в Telegram / Авито: круг обрезки неподвижен по центру,
/// фото двигается под ним пальцем, масштабируется щипком, двойным тапом
/// или ползунком. Фото всегда полностью закрывает круг.
class AvatarEditorScreen extends StatefulWidget {
  const AvatarEditorScreen({super.key, required this.path});
  final String path;

  @override
  State<AvatarEditorScreen> createState() => _AvatarEditorScreenState();
}

class _AvatarEditorScreenState extends State<AvatarEditorScreen> {
  late String _path = widget.path;
  ui.Image? _image;
  Object? _error;
  bool _saving = false;

  double _zoom = 1;
  Offset _offset = Offset.zero; // центр фото относительно центра круга, в логических px
  double _diameter = 0;
  int _rotation = 0; // четверти оборота по часовой стрелке (0..3)

  // Начало жеста.
  double _startZoom = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _image?.dispose();
      _image = null;
    });
    try {
      final bytes = await File(_path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _image = frame.image;
        _zoom = 1;
        _offset = Offset.zero;
        _rotation = 0;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  double get _baseScale {
    final img = _image;
    if (img == null || _diameter <= 0) return 1;
    return _diameter / math.min(img.width, img.height);
  }

  /// Размеры фото с учётом поворота (при 90°/270° стороны меняются местами).
  Size _rotatedSize(int rotation) {
    final img = _image!;
    final w = img.width.toDouble(), h = img.height.toDouble();
    return rotation.isOdd ? Size(h, w) : Size(w, h);
  }

  /// Размер повёрнутого фото на экране.
  Size get _displaySize => _rotatedSize(_rotation) * (_baseScale * _zoom);

  Offset _clampOffset(Offset o, double zoom, [int? rotation]) {
    if (_image == null) return Offset.zero;
    final r = _rotatedSize(rotation ?? _rotation) * (_baseScale * zoom);
    final mx = math.max(0.0, (r.width - _diameter) / 2);
    final my = math.max(0.0, (r.height - _diameter) / 2);
    return Offset(o.dx.clamp(-mx, mx), o.dy.clamp(-my, my));
  }

  /// Поворот на 90° по часовой; точка фото в центре круга остаётся в центре.
  void _rotate() {
    if (_image == null) return;
    final next = (_rotation + 1) % 4;
    setState(() {
      // Вектор «центр круга → центр фото» поворачивается вместе с фото: (x, y) → (−y, x).
      _offset = _clampOffset(Offset(-_offset.dy, _offset.dx), _zoom, next);
      _rotation = next;
    });
  }

  /// Масштаб вокруг точки focal (относительно центра круга).
  void _zoomTo(double next, [Offset focal = Offset.zero]) {
    final nz = next.clamp(_minZoom, _maxZoom);
    final k = nz / _zoom;
    setState(() {
      _offset = _clampOffset(focal - (focal - _offset) * k, nz);
      _zoom = nz;
    });
  }

  Offset _toCenter(Offset local) => local - Offset(_viewport.width / 2, _viewport.height / 2);

  void _onScaleStart(ScaleStartDetails d) {
    _startZoom = _zoom;
    _startOffset = _offset;
    _startFocal = _toCenter(d.localFocalPoint);
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_image == null) return;
    final nz = (_startZoom * d.scale).clamp(_minZoom, _maxZoom);
    final k = nz / _startZoom;
    final focal = _toCenter(d.localFocalPoint);
    // Точка фото под пальцами в начале жеста остаётся под пальцами.
    setState(() {
      _zoom = nz;
      _offset = _clampOffset(focal - (_startFocal - _startOffset) * k, nz);
    });
  }

  Offset? _doubleTapAt;

  void _onDoubleTap() {
    final focal = _doubleTapAt != null ? _toCenter(_doubleTapAt!) : Offset.zero;
    _zoomTo(_zoom > 1.5 ? 1 : 2.5, focal);
  }

  Future<void> _pickAnother() async {
    final p = await pickAvatarSource();
    if (p == null || !mounted) return;
    _path = p;
    await _load();
  }

  Future<void> _save() async {
    final img = _image;
    if (img == null || _saving) return;
    setState(() => _saving = true);
    try {
      final scale = _baseScale * _zoom;
      final size = _diameter / scale; // сторона квадрата вокруг круга, в px исходника
      final out = math.min(_outputSize, size.round()).clamp(1, _outputSize);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(Rect.fromLTWH(0, 0, out.toDouble(), out.toDouble()), Paint()..color = Colors.white);
      // Повторяем то, что на экране: начало координат — центр круга, единица —
      // экранный пиксель; затем сдвиг к центру фото, поворот и масштаб.
      canvas
        ..translate(out / 2, out / 2)
        ..scale(out / _diameter)
        ..translate(_offset.dx, _offset.dy)
        ..rotate(_rotation * math.pi / 2)
        ..scale(scale);
      canvas.drawImage(
        img,
        Offset(-img.width / 2, -img.height / 2),
        Paint()
          ..filterQuality = FilterQuality.high
          ..isAntiAlias = true,
      );
      final picture = recorder.endRecording();
      final rendered = await picture.toImage(out, out);
      picture.dispose();
      final data = await rendered.toByteData(format: ui.ImageByteFormat.png);
      rendered.dispose();
      if (data == null) throw Exception(L10n.current.photoProcessFailed);

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      if (mounted) Navigator.of(context).pop(file.path);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(context.l10n.profilePhoto, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: context.l10n.cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Column(children: [
          Expanded(child: _cropArea()),
          _controls(),
        ]),
      ),
    );
  }

  Widget _cropArea() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(context.l10n.imageOpenFailed,
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 15)),
        ),
      );
    }
    final img = _image;
    if (img == null) return const Center(child: CircularProgressIndicator(color: Colors.white));

    return LayoutBuilder(builder: (context, c) {
      final viewport = Size(c.maxWidth, c.maxHeight);
      final diameter = math.min(viewport.width, viewport.height) * _circleRatio;
      if (viewport != _viewport || diameter != _diameter) {
        _viewport = viewport;
        _diameter = diameter;
        _offset = _clampOffset(_offset, _zoom);
      }
      final disp = _displaySize;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _onScaleStart,
        onScaleUpdate: _onScaleUpdate,
        onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
        onDoubleTap: _onDoubleTap,
        child: ClipRect(
          child: Stack(children: [
            Positioned(
              left: viewport.width / 2 + _offset.dx - disp.width / 2,
              top: viewport.height / 2 + _offset.dy - disp.height / 2,
              width: disp.width,
              height: disp.height,
              child: RotatedBox(
                quarterTurns: _rotation,
                child: RawImage(image: img, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _CircleMaskPainter(diameter))),
            ),
          ]),
        ),
      );
    });
  }

  Widget _controls() {
    final ready = _image != null && !_saving;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            IconButton(
              onPressed: ready ? _rotate : null,
              icon: const Icon(Icons.rotate_right),
              color: Colors.white,
              disabledColor: Colors.white24,
              tooltip: context.l10n.rotate,
            ),
            IconButton(
              onPressed: ready && _zoom > _minZoom ? () => _zoomTo(_zoom / 1.2) : null,
              icon: const Icon(Icons.remove),
              color: Colors.white,
              disabledColor: Colors.white24,
              tooltip: context.l10n.zoomOut,
            ),
            Expanded(
              child: Slider(
                value: _zoom,
                min: _minZoom,
                max: _maxZoom,
                activeColor: Colors.white,
                inactiveColor: Colors.white24,
                onChanged: ready ? (v) => _zoomTo(v) : null,
              ),
            ),
            IconButton(
              onPressed: ready && _zoom < _maxZoom ? () => _zoomTo(_zoom * 1.2) : null,
              icon: const Icon(Icons.add),
              color: Colors.white,
              disabledColor: Colors.white24,
              tooltip: context.l10n.zoomIn,
            ),
          ]),
          Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(context.l10n.avatarHint,
                style: TextStyle(color: Colors.white60, fontSize: 13)),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : _pickAnother,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(T.rSm)),
                ),
                child: Text(context.l10n.chooseAnother),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: ready ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: T.brand,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(T.rSm)),
                ),
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(context.l10n.save),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Затемнение вокруг круга и белая окантовка круга.
class _CircleMaskPainter extends CustomPainter {
  _CircleMaskPainter(this.diameter);
  final double diameter;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Rect.fromCircle(center: size.center(Offset.zero), radius: diameter / 2);
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(circle);
    canvas.drawPath(mask, Paint()..color = const Color(0x99000000));
    canvas.drawOval(
      circle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white70,
    );
  }

  @override
  bool shouldRepaint(_CircleMaskPainter old) => old.diameter != diameter;
}
