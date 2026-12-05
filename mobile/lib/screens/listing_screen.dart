import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/panorama_view_screen.dart';
import '../widgets/spin360_viewer.dart';
import 'add_listing_screen.dart';
import 'capture360/interior_capture_screen.dart';
import 'capture360/interior_review_screen.dart';
import 'capture360/spin_capture_screen.dart';
import 'capture360/spin_review_screen.dart';
import 'chat_thread_screen.dart';
import '../l10n/l10n.dart';
import '../widgets/listing_translation.dart';
import '../widgets/realty_tour_card.dart';
import 'tour_editor_screen.dart';
import '../widgets/phone_field.dart';
import 'legal_profile_screen.dart';

/// Карточка объявления — как app/listing/[id]/page.tsx (мобильная вёрстка).
class ListingScreen extends StatefulWidget {
  const ListingScreen({super.key, required this.id});
  final int id;

  @override
  State<ListingScreen> createState() => _ListingScreenState();
}

class _ListingScreenState extends State<ListingScreen> {
  Listing? _l;
  Object? _error;
  int _page = 0;
  bool _phoneShown = false;
  int? _views;
  /// Был ли в избранном на момент загрузки — чтобы счётчик сразу реагировал на FavButton.
  bool _favAtLoad = false;
  /// Статус панорамы салона (склеивается / ошибка) — только для владельца.
  Interior360? _interior;
  bool _publishing = false;
  /// Меняется после правки тура — карточка тура перечитывает данные.
  int _tourVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _registerView();
  }

  Future<void> _registerView() async {
    try {
      final v = await context.read<Session>().api.registerView(widget.id);
      if (mounted && v != null) setState(() => _views = v);
    } catch (_) {
      // счётчик просмотров не критичен
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final session = context.read<Session>();
      final l = await session.api.listing(widget.id);
      if (mounted) {
        setState(() {
          _l = l;
          _favAtLoad = session.isFavorite(l.id);
        });
      }
      if (session.user != null && l.user?.id == session.user!.id && l.isTransport) {
        // Статус склейки салона — не критичен для показа объявления.
        try {
          final interior = (await session.api.media360(l.id)).interior;
          if (mounted) setState(() => _interior = interior);
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Публикация своего черновика. Незаполненный черновик сервер не опубликует — откроем форму.
  Future<void> _publish(Listing l) async {
    setState(() => _publishing = true);
    try {
      await context.read<Session>().api.updateListing(l.id, {'status': 'PUBLISHED'});
      if (!mounted) return;
      showInfo(context, context.l10n.listingPublished);
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      final edit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.publishFailed),
          content: Text(e.message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.close)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.finishEditing)),
          ],
        ),
      );
      if (edit == true && mounted) {
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => AddListingScreen(editing: l)),
        );
        if (changed == true) _load();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  /// Как handleChat на сайте: гостя — на вход, затем открыть переписку с продавцом.
  Future<void> _openChat(Listing l, ListingUser seller) async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    if (context.read<Session>().user?.id == seller.id) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatThreadScreen(
        listingId: l.id,
        receiverId: seller.id,
        receiver: ChatUser(seller.id, name: seller.displayName, avatarUrl: seller.avatarUrl),
        listingTitle: l.title,
      ),
    ));
  }

  /// Съёмка 360° → проверка → отправка. «Переснять» возвращает на камеру.
  Future<void> _capture360(Listing l) async {
    final nav = Navigator.of(context);
    while (mounted) {
      final frames = await nav.push<List<String>>(
        MaterialPageRoute(builder: (_) => const SpinCaptureScreen(), fullscreenDialog: true),
      );
      if (frames == null || frames.isEmpty || !mounted) return;
      final result = await nav.push<SpinReviewResult>(
        MaterialPageRoute(builder: (_) => SpinReviewScreen(listingId: l.id, frames: frames)),
      );
      if (result == SpinReviewResult.uploaded) {
        _load();
        return;
      }
      if (result != SpinReviewResult.retake) return;
    }
  }

  Widget _interiorCard(Listing l) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 2,
        child: Material(
          color: const Color(0xFF111827),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PanoramaViewScreen(listingId: l.id)),
            ),
            child: Stack(fit: StackFit.expand, children: [
              NetImage(l.previewInterior),
              Center(
                child: DecoratedBox(
                  decoration: ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.panorama_photosphere, size: 20),
                      SizedBox(width: 8),
                      Text(context.l10n.view360Interior, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// Съёмка салона → проверка → отправка на склейку. «Переснять» возвращает на камеру.
  Future<void> _captureInterior(Listing l) async {
    final nav = Navigator.of(context);
    while (mounted) {
      final shots = await nav.push<List<InteriorShot>>(
        MaterialPageRoute(builder: (_) => const InteriorCaptureScreen(), fullscreenDialog: true),
      );
      if (shots == null || shots.isEmpty || !mounted) return;
      final result = await nav.push<SpinReviewResult>(
        MaterialPageRoute(builder: (_) => InteriorReviewScreen(listingId: l.id, shots: shots)),
      );
      if (result == SpinReviewResult.uploaded) {
        _load();
        return;
      }
      if (result != SpinReviewResult.retake) return;
    }
  }

  Future<void> _deleteInterior(Listing l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteInteriorQ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<Session>().api.deleteInterior(l.id);
      if (mounted) {
        showInfo(context, context.l10n.interiorDeleted);
        _interior = null;
        _load();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete360(Listing l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteSpinQ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<Session>().api.deleteSpin(l.id);
      if (mounted) {
        showInfo(context, context.l10n.spinDeleted);
        _load();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      showInfo(context, context.l10n.linkOpenFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    return Scaffold(
      appBar: AppBar(
        title: const Logo(size: 18),
        actions: [if (l != null) Padding(padding: const EdgeInsets.only(right: 12), child: FavButton(listingId: l.id))],
      ),
      body: _error != null
          ? Padding(padding: const EdgeInsets.all(14), child: ErrorBox(error: _error!, onRetry: _load))
          : l == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
                    children: [
                      _gallery(l),
                      if (l.has360 && l.preview360 != null) ...[
                        const SizedBox(height: 14),
                        // Отдельным блоком, а не страницей PageView — чтобы свайп вращения
                        // не конфликтовал с листанием фото.
                        Spin360Viewer(key: ValueKey(l.preview360), listingId: l.id, previewUrl: l.preview360!),
                      ],
                      if (l.hasInterior && l.previewInterior != null) ...[
                        const SizedBox(height: 14),
                        _interiorCard(l),
                      ],
                      if (l.hasTour) ...[
                        const SizedBox(height: 14),
                        RealtyTourCard(key: ValueKey('tour-${l.id}-$_tourVersion'), listingId: l.id),
                      ],
                      const SizedBox(height: 14),
                      _main(l),
                      const SizedBox(height: 14),
                      _seller(l),
                    ],
                  ),
                ),
    );
  }

  Widget _gallery(Listing l) {
    final media = l.images;
    return Container(
      decoration: T.cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: media.isEmpty
            ? const NetImage(null, iconSize: 56)
            : Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: media.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) {
                      final m = media[i];
                      if (m.isImage) {
                        return GestureDetector(
                          onTap: () => _fullscreen(media.where((e) => e.isImage).toList(), m),
                          child: NetImage(m.url),
                        );
                      }
                      return InkWell(
                        onTap: () => _open(Uri.parse(context.read<Session>().api.media(m.url)!)),
                        child: Container(
                          color: const Color(0xFF111827),
                          alignment: Alignment.center,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 56),
                            SizedBox(height: 8),
                            Text(context.l10n.video, style: const TextStyle(color: Colors.white70)),
                          ]),
                        ),
                      );
                    },
                  ),
                  if (media.length > 1)
                    Positioned(
                      bottom: 10,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          media.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _page ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _page ? Colors.white : const Color(0x99FFFFFF),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  void _fullscreen(List<ListingImage> images, ListingImage start) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: PageView(
          controller: PageController(initialPage: images.indexOf(start)),
          children: [
            for (final img in images) InteractiveViewer(child: NetImage(img.url, fit: BoxFit.contain)),
          ],
        ),
      ),
    ));
  }

  Widget _main(Listing l) {
    final car = [
      if (l.carMake != null) l.carMake!.name,
      if (l.carModel != null) l.carModel!.name,
      if (l.carYear != null) context.l10n.yearShort(l.carYear!),
    ].join(' ');
    final kv = [
      if (l.category != null) (context.l10n.category, l.category!.name),
      if (l.cityLabel != null) (context.l10n.city, l.cityLabel!),
      if (car.isNotEmpty) (context.l10n.car, car),
      for (final a in l.attributes) (a.label, a.unit != null ? '${a.value} ${a.unit}' : a.value),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: T.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (l.isDraft || !l.isActive) ...[
            Badge2(l.isDraft ? context.l10n.draft : context.l10n.unpublished, color: T.muted),
            const SizedBox(height: 10),
          ],
          Text(formatPrice(l.price),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: T.price, letterSpacing: -0.6)),
          const SizedBox(height: 6),
          Text(l.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 8),
          Row(children: [
            if (l.cityLabel != null) ...[
              const Icon(Icons.place_outlined, size: 14, color: T.muted),
              const SizedBox(width: 3),
              Text(l.cityLabel!, style: T.mutedText),
              const Text('  ·  ', style: T.mutedText),
            ],
            Text(formatDate(l.createdAt), style: T.mutedText),
          ]),
          if (kv.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(context.l10n.specs, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (_, c) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (k, v) in kv)
                    Container(
                      width: (c.maxWidth - 8) / 2,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: T.soft,
                        borderRadius: BorderRadius.circular(T.rSm),
                        border: Border.all(color: T.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(k, style: const TextStyle(fontSize: 11, color: T.muted)),
                        const SizedBox(height: 3),
                        Text(v, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                ],
              ),
            ),
          ],
          if (l.description.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            TranslatableDescription(listing: l),
          ],
          const Divider(height: 32),
          _stats(l),
        ],
      ),
    );
  }

  Widget _stats(Listing l) {
    final fav = context.watch<Session>().isFavorite(l.id);
    final favorites = l.favoritesCount - (_favAtLoad ? 1 : 0) + (fav ? 1 : 0);
    return ListingStats(
      views: _views ?? l.viewsCount,
      favorites: favorites < 0 ? 0 : favorites,
    );
  }

  Widget _seller(Listing l) {
    final session = context.watch<Session>();
    final u = l.user;
    final isOwner = session.user != null && u != null && session.user!.id == u.id;
    final phone = u?.phone;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: T.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.seller, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: T.brandLight, shape: BoxShape.circle),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: u?.avatarUrl != null
                  ? SizedBox.expand(child: NetImage(u!.avatarUrl, iconSize: 18))
                  : Text(
                      (u?.displayName ?? '?').characters.first.toUpperCase(),
                      style: const TextStyle(color: T.brand, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(u?.displayName ?? context.l10n.seller, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  if (u != null) AccountTypeBadge(u.accountType),
                  if (u != null && u.isVerifiedSeller) const VerifiedSellerBadge(),
                ]),
                const SizedBox(height: 2),
                Text(isOwner ? context.l10n.yourListing : (u?.legalName ?? context.l10n.seller),
                    style: T.mutedText.copyWith(fontSize: 12)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          if (isOwner && l.isDraft) ...[
            _StatusNote(icon: Icons.edit_note, text: context.l10n.draftNote),
            FilledButton.icon(
              onPressed: _publishing ? null : () => _publish(l),
              icon: const Icon(Icons.publish_rounded, size: 18),
              label: Text(_publishing ? context.l10n.publishing : context.l10n.publish),
            ),
            const SizedBox(height: 8),
          ],
          if (isOwner)
            FilledButton.icon(
              onPressed: () async {
                final changed = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => AddListingScreen(editing: l)),
                );
                if (changed == true) _load();
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(context.l10n.edit),
            ),
          if (isOwner) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _capture360(l),
              icon: const Icon(Icons.threesixty_rounded, size: 18),
              label: Text(l.has360 ? context.l10n.reshootSpin : context.l10n.shootSpin),
            ),
            if (l.has360)
              TextButton(
                onPressed: () => _delete360(l),
                child: Text(context.l10n.deleteSpin),
              ),
            if (l.isRealEstate) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('edit-tour'),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TourEditorScreen(listingId: l.id)),
                  );
                  if (!mounted) return;
                  setState(() => _tourVersion++);
                  _load();
                },
                icon: const Icon(Icons.panorama_photosphere, size: 18),
                label: Text(context.l10n.tourEdit),
              ),
            ],
            if (l.isTransport) ...[
              if (_interior?.isProcessing == true)
                _StatusNote(icon: Icons.hourglass_top, text: context.l10n.interiorStitching),
              if (_interior?.isFailed == true)
                _StatusNote(
                  icon: Icons.error_outline,
                  text: _interior!.error ?? context.l10n.interiorStitchFailed,
                  error: true,
                ),
              OutlinedButton.icon(
                onPressed: _interior?.isProcessing == true ? null : () => _captureInterior(l),
                icon: const Icon(Icons.panorama_photosphere, size: 18),
                label: Text(l.hasInterior ? context.l10n.reshootInterior : context.l10n.shootInterior),
              ),
              if (l.hasInterior || _interior != null)
                TextButton(
                  onPressed: () => _deleteInterior(l),
                  child: Text(context.l10n.deleteInterior),
                ),
            ],
          ] else ...[
            if (phone != null && phone.isNotEmpty)
              FilledButton.icon(
                onPressed: () {
                  if (!_phoneShown) {
                    setState(() => _phoneShown = true);
                  } else {
                    _open(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));
                  }
                },
                icon: const Icon(Icons.call_outlined, size: 18),
                label: Text(_phoneShown ? context.l10n.callPhone(formatPhone(phone)) : context.l10n.showPhone),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: u == null ? null : () => _openChat(l, u),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: Text(context.l10n.writeToChat),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusNote extends StatelessWidget {
  const _StatusNote({required this.icon, required this.text, this.error = false});
  final IconData icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? const Color(0xFFDC2626) : const Color(0xFF6B7280);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color))),
      ]),
    );
  }
}
