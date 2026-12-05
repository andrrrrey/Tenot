import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/session.dart';
import '../../widgets/common.dart';
import 'interior_capture_screen.dart';
import 'spin_review_screen.dart' show SpinReviewResult;
import 'upload360.dart';
import '../../l10n/l10n.dart';

/// Проверка снимков салона и отправка на склейку.
///
/// Возвращает [SpinReviewResult.uploaded] (склейка запущена/готова), [SpinReviewResult.retake] или null.
/// Без [listingId] (объявление ещё не создано) снимки не отправляются — возвращается
/// [SpinReviewResult.accepted], а загрузку делает форма объявления после сохранения.
class InteriorReviewScreen extends StatefulWidget {
  const InteriorReviewScreen({super.key, this.listingId, required this.shots, this.roomId});
  final int? listingId;

  /// Комната 360°-тура (недвижимость): склейка идёт в неё, а не в панораму салона.
  final int? roomId;
  final List<InteriorShot> shots;

  @override
  State<InteriorReviewScreen> createState() => _InteriorReviewScreenState();
}

enum _Stage { review, uploading, stitching, done, failed }

class _InteriorReviewScreenState extends State<InteriorReviewScreen> {
  static const _pollEvery = Duration(seconds: 4);
  static const _pollFor = Duration(minutes: 6);

  _Stage _stage = _Stage.review;
  int _sent = 0;
  String? _error;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    final listingId = widget.listingId;
    if (listingId == null) {
      Navigator.of(context).pop(SpinReviewResult.accepted);
      return;
    }
    final api = context.read<Session>().api;
    setState(() {
      _stage = _Stage.uploading;
      _sent = 0;
    });
    try {
      void progress(int n) {
        if (mounted) setState(() => _sent = n);
      }

      final roomId = widget.roomId;
      if (roomId != null) {
        await uploadRoom(api, listingId, roomId, widget.shots, onProgress: progress);
      } else {
        await uploadInterior(api, listingId, widget.shots, onProgress: progress);
      }
      if (!mounted) return;
      setState(() => _stage = _Stage.stitching);
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() => _stage = _Stage.review);
      showError(context, e);
    }
  }

  void _startPolling() {
    final started = DateTime.now();
    final api = context.read<Session>().api;
    _poll = Timer.periodic(_pollEvery, (t) async {
      try {
        final ({bool processing, bool failed, String? error})? st;
        if (widget.roomId != null) {
          final rooms = (await api.listingTour(widget.listingId!)).rooms;
          final room = rooms.where((r) => r.id == widget.roomId).firstOrNull;
          st = room == null ? null : (processing: room.isProcessing, failed: room.isFailed, error: room.error);
        } else {
          final interior = (await api.media360(widget.listingId!)).interior;
          st = interior == null ? null : (processing: interior.isProcessing, failed: interior.isFailed, error: interior.error);
        }
        if (!mounted) return;
        if (st == null || st.failed) {
          t.cancel();
          setState(() {
            _stage = _Stage.failed;
            _error = st?.error ?? context.l10n.stitchFailed;
          });
        } else if (!st.processing) {
          t.cancel();
          setState(() => _stage = _Stage.done);
        }
      } catch (_) {
        // сеть пропала — попробуем на следующем шаге
      }
      if (DateTime.now().difference(started) > _pollFor) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.shots.length;
    return PopScope(
      canPop: _stage != _Stage.uploading,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.roomId != null ? context.l10n.tourRoomPanorama : context.l10n.interior360)),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (_stage == _Stage.review || _stage == _Stage.uploading) ...[
              Text(context.l10n.interiorReviewHint(total),
                  style: const TextStyle(fontSize: 13, height: 1.35)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 9 / 16,
                children: [
                  for (final s in widget.shots)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(File(s.path), fit: BoxFit.cover, cacheWidth: 200),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            switch (_stage) {
              _Stage.review => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  FilledButton.icon(
                    onPressed: _send,
                    icon: Icon(widget.listingId == null ? Icons.check : Icons.cloud_upload_outlined),
                    label: Text(widget.listingId == null ? context.l10n.addToListing : context.l10n.sendToStitch),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(SpinReviewResult.retake),
                    icon: const Icon(Icons.replay),
                    label: Text(context.l10n.reshoot),
                  ),
                ]),
              _Stage.uploading => Column(children: [
                  LinearProgressIndicator(value: total == 0 ? null : _sent / total),
                  const SizedBox(height: 8),
                  Text(_sent < total ? context.l10n.uploadingProgress(_sent, total) : context.l10n.sendingToStitch),
                ]),
              _Stage.stitching => _Status(
                  icon: const SizedBox(width: 36, height: 36, child: CircularProgressIndicator()),
                  title: context.l10n.stitchingTitle,
                  text: context.l10n.stitchingText,
                  action: FilledButton(
                    onPressed: () => Navigator.of(context).pop(SpinReviewResult.uploaded),
                    child: Text(context.l10n.close),
                  ),
                ),
              _Stage.done => _Status(
                  icon: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 40),
                  title: widget.roomId != null ? context.l10n.tourRoomReadyTitle : context.l10n.interiorReadyTitle,
                  text: context.l10n.interiorReadyText,
                  action: FilledButton(
                    onPressed: () => Navigator.of(context).pop(SpinReviewResult.uploaded),
                    child: Text(context.l10n.toListing),
                  ),
                ),
              _Stage.failed => _Status(
                  icon: const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 40),
                  title: context.l10n.stitchFailedTitle,
                  text: _error ?? '',
                  action: FilledButton(
                    onPressed: () => Navigator.of(context).pop(SpinReviewResult.retake),
                    child: Text(context.l10n.reshoot),
                  ),
                ),
            },
          ],
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.icon, required this.title, required this.text, required this.action});
  final Widget icon;
  final String title;
  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(children: [
          icon,
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.35)),
          const SizedBox(height: 18),
          action,
        ]),
      );
}
