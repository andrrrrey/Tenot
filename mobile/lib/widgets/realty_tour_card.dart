import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/session.dart';
import '../theme.dart';
import 'common.dart';
import 'panorama_view_screen.dart';

/// План помещения с точками комнат (просмотр и редактор). [onTapPlan] получает доли 0..1.
class TourPlanImage extends StatelessWidget {
  const TourPlanImage({
    super.key,
    required this.plan,
    required this.rooms,
    this.onRoom,
    this.onTapPlan,
    this.activeRoomId,
  });
  final TourPlan plan;
  final List<TourRoom> rooms;
  final ValueChanged<TourRoom>? onRoom;
  final void Function(double x, double y)? onTapPlan;
  final int? activeRoomId;

  @override
  Widget build(BuildContext context) {
    final placed = rooms.where((r) => r.planId == plan.id && r.isPlaced).toList();
    return AspectRatio(
      aspectRatio: plan.aspect,
      child: LayoutBuilder(builder: (context, c) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onTapPlan == null
              ? null
              : (d) => onTapPlan!(
                    (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0),
                    (d.localPosition.dy / c.maxHeight).clamp(0.0, 1.0),
                  ),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(color: Colors.white, child: NetImage(plan.url, fit: BoxFit.contain)),
              ),
            ),
            for (final r in placed)
              Positioned(
                left: r.x! * c.maxWidth - 15,
                top: r.y! * c.maxHeight - 15,
                child: _Dot(room: r, active: r.id == activeRoomId, onTap: onRoom == null ? null : () => onRoom!(r)),
              ),
          ]),
        );
      }),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.room, required this.active, this.onTap});
  final TourRoom room;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey('tour-dot-${room.id}'),
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active ? const Color(0xFFF59E0B) : T.brand,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
          ),
          child: const Icon(Icons.threesixty, size: 15, color: Colors.white),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(color: const Color(0xD9111827), borderRadius: BorderRadius.circular(6)),
          child: Text(room.name, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/// 360°-тур на карточке объявления: план с точками (вкладки этажей) и лента комнат.
class RealtyTourCard extends StatefulWidget {
  const RealtyTourCard({super.key, required this.listingId});
  final int listingId;

  @override
  State<RealtyTourCard> createState() => _RealtyTourCardState();
}

class _RealtyTourCardState extends State<RealtyTourCard> {
  ListingTour? _tour;
  int _plan = 0;

  @override
  void initState() {
    super.initState();
    context.read<Session>().api.listingTour(widget.listingId).then((t) {
      if (mounted) setState(() => _tour = t);
    }).catchError((_) {});
  }

  void _open(List<TourRoom> rooms, TourRoom room) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PanoramaViewScreen(listingId: widget.listingId, rooms: rooms, initialIndex: rooms.indexOf(room)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tour = _tour;
    if (tour == null) return const SizedBox.shrink();
    final rooms = tour.readyRooms;
    if (rooms.isEmpty) return const SizedBox.shrink();
    final t = context.l10n;
    final plans = tour.plans.where((p) => rooms.any((r) => r.planId == p.id && r.isPlaced)).toList();
    final plan = plans.isEmpty ? null : plans[_plan.clamp(0, plans.length - 1)];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: T.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.panorama_photosphere, size: 20, color: T.brand),
          const SizedBox(width: 8),
          Expanded(child: Text(t.tourTitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
        ]),
        if (plans.length > 1) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (var i = 0; i < plans.length; i++)
              ChoiceChip(
                label: Text(plans[i].title ?? t.tourPlanN(i + 1)),
                selected: i == _plan,
                onSelected: (_) => setState(() => _plan = i),
              ),
          ]),
        ],
        if (plan != null) ...[
          const SizedBox(height: 10),
          TourPlanImage(plan: plan, rooms: rooms, onRoom: (r) => _open(rooms, r)),
          const SizedBox(height: 6),
          Text(t.tourHint, style: T.mutedText.copyWith(fontSize: 12)),
        ],
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: rooms.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final r = rooms[i];
              return InkWell(
                key: ValueKey('tour-room-${r.id}'),
                onTap: () => _open(rooms, r),
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 140,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(width: 140, height: 70, child: NetImage(r.previewUrl)),
                    ),
                    const SizedBox(height: 4),
                    Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
