import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/realty_tour_card.dart';
import 'capture360/interior_capture_screen.dart';
import 'capture360/interior_review_screen.dart';
import 'capture360/spin_review_screen.dart' show SpinReviewResult;

/// Редактор 360°-тура по недвижимости: планы, комнаты, панорамы (файл или съёмка), точки на плане.
/// Изменения сохраняются сразу; комнаты в склейке обновляются опросом.
class TourEditorScreen extends StatefulWidget {
  const TourEditorScreen({super.key, required this.listingId, this.picker});
  final int listingId;

  /// Выбор файла из галереи (подменяется в тестах). Возвращает путь или null.
  final Future<String?> Function({required bool panorama})? picker;

  @override
  State<TourEditorScreen> createState() => _TourEditorScreenState();
}

class _TourEditorScreenState extends State<TourEditorScreen> {
  late final api = context.read<Session>().api;
  ListingTour? _tour;
  Object? _loadError;
  int _plan = 0;
  int? _placing;
  bool _busy = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final t = await api.listingTour(widget.listingId);
      if (!mounted) return;
      setState(() {
        _tour = t;
        _loadError = null;
      });
      _poll?.cancel();
      if (t.rooms.any((r) => r.isProcessing)) _poll = Timer(const Duration(seconds: 5), _load);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() => _busy = true);
    try {
      await fn();
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _pick({required bool panorama}) async {
    if (widget.picker != null) return widget.picker!(panorama: panorama);
    // Панорама: до 8192 px по ширине, чтобы уложиться в лимит загрузки 25 МБ
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: panorama ? 8192 : 2560,
      imageQuality: 90,
    );
    return f?.path;
  }

  Future<String?> _ask(String title, {String initial = ''}) async {
    final r = await showDialog<String>(context: context, builder: (_) => _NameDialog(title: title, initial: initial));
    final v = r?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  Future<bool> _confirm(String q) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(q),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.delete)),
          ],
        ),
      ) ==
      true;

  Future<void> _addPlan() async {
    final path = await _pick(panorama: false);
    if (path == null || !mounted) return;
    await _run(() async {
      await api.uploadTourPlan(widget.listingId, path);
      _plan = _tour?.plans.length ?? 0;
    });
  }

  Future<void> _addRoom() async {
    final name = await _ask(context.l10n.tourRoomName);
    if (name == null) return;
    await _run(() async {
      await api.createTourRoom(widget.listingId, name);
    });
  }

  Future<void> _uploadPanorama(TourRoom r) async {
    final path = await _pick(panorama: true);
    if (path == null || !mounted) return;
    await _run(() async {
      await api.setTourRoomPanorama(widget.listingId, r.id, path);
    });
  }

  /// Съёмка → проверка → склейка на сервере в эту комнату. «Переснять» возвращает на камеру.
  Future<void> _shoot(TourRoom r) async {
    final nav = Navigator.of(context);
    while (mounted) {
      final shots = await nav.push<List<InteriorShot>>(
        MaterialPageRoute(builder: (_) => InteriorCaptureScreen(roomName: r.name), fullscreenDialog: true),
      );
      if (shots == null || shots.isEmpty || !mounted) break;
      final result = await nav.push<SpinReviewResult>(
        MaterialPageRoute(builder: (_) => InteriorReviewScreen(listingId: widget.listingId, roomId: r.id, shots: shots)),
      );
      if (result != SpinReviewResult.retake) break;
    }
    if (mounted) _load();
  }

  Future<void> _roomMenu(TourRoom r, String action) async {
    final t = context.l10n;
    switch (action) {
      case 'rename':
        final name = await _ask(t.tourRoomRename, initial: r.name);
        if (name != null) await _run(() async => api.updateTourRoom(widget.listingId, r.id, {'name': name}));
      case 'unplace':
        await _run(() async => api.updateTourRoom(widget.listingId, r.id, {'planId': null}));
      case 'delete':
        if (await _confirm(t.tourRoomDeleteQ(r.name))) await _run(() => api.deleteTourRoom(widget.listingId, r.id));
    }
  }

  String _status(TourRoom r) {
    final t = context.l10n;
    final s = switch (r.status) {
      'ready' => t.tourRoomReady,
      'processing' => t.tourRoomProcessing,
      'failed' => '${t.tourRoomFailed}${r.error != null ? ': ${r.error}' : ''}',
      _ => t.tourRoomEmpty,
    };
    return r.isPlaced ? '$s · ${t.tourOnPlan}' : s;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final tour = _tour;
    return Scaffold(
      appBar: AppBar(title: Text(t.tourEdit)),
      body: tour == null
          ? (_loadError != null
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorBox(error: _loadError!, onRetry: _load))
              : const Center(child: CircularProgressIndicator()))
          : _body(tour),
    );
  }

  Widget _body(ListingTour tour) {
    final t = context.l10n;
    final plan = tour.plans.isEmpty ? null : tour.plans[_plan.clamp(0, tour.plans.length - 1)];
    final placing = tour.rooms.where((r) => r.id == _placing).firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(t.tourEditIntro, style: T.mutedText.copyWith(fontSize: 12.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (var i = 0; i < tour.plans.length; i++)
            ChoiceChip(
              label: Text(tour.plans[i].title ?? t.tourPlanN(i + 1)),
              selected: i == _plan,
              onSelected: (_) => setState(() => _plan = i),
            ),
          ActionChip(
            key: const ValueKey('tour-add-plan'),
            avatar: const Icon(Icons.add, size: 18),
            label: Text(t.tourAddPlan),
            onPressed: _busy ? null : _addPlan,
          ),
        ]),
        if (plan != null) ...[
          const SizedBox(height: 10),
          if (placing != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(t.tourRoomPlacing(placing.name), style: const TextStyle(color: T.brand, fontWeight: FontWeight.w600)),
            ),
          TourPlanImage(
            key: const ValueKey('tour-plan'),
            plan: plan,
            rooms: tour.rooms,
            activeRoomId: _placing,
            onTapPlan: placing == null
                ? null
                : (x, y) {
                    setState(() => _placing = null);
                    _run(() async => api.updateTourRoom(widget.listingId, placing.id, {'planId': plan.id, 'x': x, 'y': y}));
                  },
          ),
          Row(children: [
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      final title = await _ask(t.tourPlanTitle, initial: plan.title ?? '');
                      if (title != null) await _run(() => api.updateTourPlan(widget.listingId, plan.id, title: title));
                    },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(t.tourPlanTitle),
            ),
            const Spacer(),
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (await _confirm(t.tourDeletePlanQ)) {
                        await _run(() async {
                          await api.deleteTourPlan(widget.listingId, plan.id);
                          _plan = 0;
                        });
                      }
                    },
              child: Text(t.tourDeletePlan),
            ),
          ]),
        ],
        const SizedBox(height: 8),
        if (tour.rooms.isEmpty) Text(t.tourNoRooms, style: T.mutedText),
        for (final r in tour.rooms) _roomTile(r, plan),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('tour-add-room'),
          onPressed: _busy ? null : _addRoom,
          icon: const Icon(Icons.add),
          label: Text(t.tourAddRoom),
        ),
      ],
    );
  }

  Widget _roomTile(TourRoom r, TourPlan? plan) {
    final t = context.l10n;
    return Container(
      key: ValueKey('tour-room-${r.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _placing == r.id ? T.brandLight : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: T.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 80, height: 40, child: NetImage(r.previewUrl, iconSize: 18)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(_status(r), style: T.mutedText.copyWith(fontSize: 12, color: r.isFailed ? Colors.red : null)),
            ]),
          ),
          PopupMenuButton<String>(
            onSelected: (a) => _roomMenu(r, a),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'rename', child: Text(t.tourRoomRename)),
              if (r.planId != null) PopupMenuItem(value: 'unplace', child: Text(t.tourRoomUnplace)),
              PopupMenuItem(value: 'delete', child: Text(t.delete)),
            ],
          ),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 4, children: [
          OutlinedButton.icon(
            onPressed: _busy || r.isProcessing ? null : () => _uploadPanorama(r),
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: Text(t.tourRoomUpload),
          ),
          OutlinedButton.icon(
            onPressed: _busy || r.isProcessing ? null : () => _shoot(r),
            icon: const Icon(Icons.panorama_photosphere, size: 18),
            label: Text(t.tourRoomShoot),
          ),
          if (plan != null)
            OutlinedButton.icon(
              key: ValueKey('tour-place-${r.id}'),
              onPressed: _busy ? null : () => setState(() => _placing = _placing == r.id ? null : r.id),
              icon: const Icon(Icons.place_outlined, size: 18),
              label: Text(t.tourRoomPlace),
            ),
        ]),
      ]),
    );
  }
}

/// Диалог ввода названия. Контроллер живёт вместе с диалогом — не освобождается
/// раньше, чем закончится анимация закрытия.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('tour-name-input'),
        controller: _c,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, _c.text), child: Text(t.save)),
      ],
    );
  }
}
