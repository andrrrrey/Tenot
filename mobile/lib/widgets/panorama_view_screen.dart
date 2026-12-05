import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:panorama_viewer/panorama_viewer.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/session.dart';
import '../l10n/l10n.dart';

/// Полноэкранный просмотр панорамы 360°: пальцем или поворотом телефона.
/// Без [rooms] — панорама салона объявления; с [rooms] — комнаты тура с переходом между ними.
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

  List<TourRoom>? get _rooms => widget.rooms;

  @override
  void initState() {
    super.initState();
    _load();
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
      if (mounted) setState(() => _url = url);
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
          IconButton(
            tooltip: _sensors ? context.l10n.fingerControl : context.l10n.moveWithPhone,
            onPressed: () => setState(() => _sensors = !_sensors),
            icon: Icon(_sensors ? Icons.screen_rotation : Icons.touch_app_outlined),
          ),
        ],
      ),
      bottomNavigationBar: (_rooms?.length ?? 0) > 1 ? _roomBar() : null,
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
              : PanoramaViewer(
                  key: ValueKey('$_sensors-$url'),
                  sensorControl: _sensors ? SensorControl.orientation : SensorControl.none,
                  minZoom: 1,
                  maxZoom: 4,
                  child: Image(
                    image: CachedNetworkImageProvider(url, headers: const {'user-agent': 'TenotApp/1.0 (Flutter)'}),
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
