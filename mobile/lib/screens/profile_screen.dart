import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pickers.dart';
import 'add_listing_screen.dart';
import 'auth_screen.dart';
import 'avatar_editor_screen.dart';
import '../l10n/l10n.dart';
import '../widgets/language_switch.dart';
import '../widgets/phone_field.dart';
import 'legal_profile_screen.dart';

/// Личный кабинет — как app/me: профиль, аватар, мои объявления.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

enum _Tab { active, drafts, archived }

class ProfileScreenState extends State<ProfileScreen> {
  List<Listing>? _mine;
  Object? _error;
  _Tab _tab = _Tab.active;
  bool _avatarBusy = false;

  Future<void> reload() async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) return;
    setState(() => _error = null);
    try {
      final mine = await session.api.myListings();
      if (mounted) setState(() => _mine = mine);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> _changeAvatar() async {
    // Фото сначала проходит через редактор: пользователь сам выбирает область в круге.
    final path = await pickAndEditAvatar(context);
    if (path == null || !mounted) return;
    final session = context.read<Session>();
    setState(() => _avatarBusy = true);
    try {
      session.setUser(await session.api.uploadAvatar(path));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _editProfile() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: T.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(T.rXl))),
      builder: (_) => const _EditProfileSheet(),
    );
    if (saved == true && mounted) showInfo(context, context.l10n.profileSaved);
  }

  Future<void> _toggle(Listing l) async {
    try {
      await context.read<Session>().api.toggleListing(l.id, !l.isActive);
      reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(Listing l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n.deleteListingQ),
        content: Text(context.l10n.deleteListingText(l.title)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: T.favorite),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<Session>().api.deleteListing(l.id);
      reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Публикация черновика. Если черновик заполнен не полностью — предлагаем дописать его в форме.
  Future<void> _publish(Listing l) async {
    try {
      await context.read<Session>().api.updateListing(l.id, {'status': 'PUBLISHED'});
      if (!mounted) return;
      showInfo(context, context.l10n.listingPublished);
      setState(() => _tab = _Tab.active);
      reload();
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
      if (edit == true && mounted) _edit(l);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _edit(Listing l) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddListingScreen(editing: l)),
    );
    if (changed == true) reload();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final user = session.user;
    return Scaffold(
      appBar: AppBar(
        title: Text(user == null ? context.l10n.login : context.l10n.account),
        actions: [
          if (user != null)
            IconButton(
              tooltip: context.l10n.logout,
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                await session.logout();
                setState(() => _mine = null);
              },
            ),
        ],
      ),
      body: user == null
          ? ListView(padding: const EdgeInsets.all(14), children: [
              AuthForm(onDone: reload),
              const SizedBox(height: 14),
              SettingsCard(decoration: T.cardDecoration()),
            ])
          : RefreshIndicator(
              onRefresh: () async {
                await session.refreshUser();
                await reload();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
                children: [
                  _profileCard(user),
                  const SizedBox(height: 14),
                  SettingsCard(
                    decoration: T.cardDecoration(),
                    extra: [
                      const SizedBox(height: 6),
                      // Свой Material: у карточки есть фон, иначе не видно отклика на нажатие
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.business_center_outlined),
                          title: Text(context.l10n.legalMenu, style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const LegalProfileScreen())),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SectionTitle(context.l10n.myListings),
                  _tabs(),
                  const SizedBox(height: 12),
                  ..._myListings(),
                ],
              ),
            ),
    );
  }

  Widget _profileCard(UserProfile user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: T.cardDecoration(),
      child: Column(children: [
        Row(children: [
          GestureDetector(
            onTap: _avatarBusy ? null : _changeAvatar,
            child: Stack(children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: T.brandLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: T.shadowSm,
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: _avatarBusy
                    ? const CircularProgressIndicator(strokeWidth: 2)
                    : user.avatarUrl != null
                        ? SizedBox.expand(child: ClipOval(child: NetImage(user.avatarUrl, iconSize: 20)))
                        : Text(user.displayName.characters.first.toUpperCase(),
                            style: const TextStyle(color: T.brand, fontSize: 24, fontWeight: FontWeight.w700)),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: T.brand,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.photo_camera, size: 12, color: Colors.white),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
              if (user.isVerifiedSeller)
                const Padding(padding: EdgeInsets.only(top: 3), child: VerifiedSellerBadge()),
              if (user.accountType != 'PERSON')
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    AccountTypeBadge(user.accountType),
                    if (user.legalName != null) Text(user.legalName!, style: T.mutedText.copyWith(fontSize: 12.5)),
                  ]),
                ),
              const SizedBox(height: 3),
              Text(user.email, style: T.mutedText),
              if (user.phone != null && user.phone!.isNotEmpty) Text(formatPhone(user.phone!), style: T.mutedText),
              if (user.city != null)
                Row(children: [
                  const Icon(Icons.place_outlined, size: 13, color: T.muted),
                  const SizedBox(width: 2),
                  Text(user.city!.name, style: T.mutedText),
                ]),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(context.l10n.editProfile),
          ),
        ),
      ]),
    );
  }

  Widget _tabs() {
    final all = _mine ?? [];
    int count(_Tab t) => all.where((l) => _inTab(l, t)).length;
    Widget seg(_Tab t, String label) {
      final active = _tab == t;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _tab = t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(T.rXs),
              boxShadow: active ? T.shadowSm : null,
            ),
            alignment: Alignment.center,
            child: Text('$label ${_mine == null ? '' : count(t)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? T.text : T.muted,
                )),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0x0D000000), borderRadius: BorderRadius.circular(T.rSm)),
      child: Row(children: [
        seg(_Tab.active, context.l10n.tabActive),
        seg(_Tab.drafts, context.l10n.tabDrafts),
        seg(_Tab.archived, context.l10n.tabArchived),
      ]),
    );
  }

  bool _inTab(Listing l, _Tab t) => switch (t) {
        _Tab.active => !l.isDraft && l.isActive,
        _Tab.drafts => l.isDraft,
        _Tab.archived => !l.isDraft && !l.isActive,
      };

  List<Widget> _myListings() {
    if (_error != null) return [ErrorBox(error: _error!, onRetry: reload)];
    if (_mine == null) {
      return [const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))];
    }
    final items = _mine!.where((l) => _inTab(l, _tab)).toList();
    if (items.isEmpty) {
      return [
        EmptyState(
          icon: Icons.inventory_2_outlined,
          title: context.l10n.emptyHere,
          text: context.l10n.emptyHereText,
        ),
      ];
    }
    return [
      for (final l in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _MyListingTile(
            listing: l,
            onEdit: () => _edit(l),
            onToggle: l.isDraft ? null : () => _toggle(l),
            onPublish: l.isDraft ? () => _publish(l) : null,
            onDelete: () => _delete(l),
          ),
        ),
    ];
  }
}

class _MyListingTile extends StatelessWidget {
  const _MyListingTile({
    required this.listing,
    required this.onEdit,
    this.onToggle,
    this.onPublish,
    required this.onDelete,
  });
  final Listing listing;
  final VoidCallback onEdit;
  final VoidCallback? onToggle;
  final VoidCallback? onPublish;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Container(
      decoration: T.cardDecoration(radius: T.r, shadow: T.shadowSm),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => openListing(context, l.id),
          child: Row(children: [
            SizedBox(width: 96, height: 96, child: NetImage(l.coverUrl, iconSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.3)),
                const SizedBox(height: 4),
                Text(formatPrice(l.price),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: T.price)),
                const SizedBox(height: 2),
                Text(formatDate(l.createdAt), style: T.mutedText.copyWith(fontSize: 11.5)),
                const SizedBox(height: 4),
                ListingStats(views: l.viewsCount, favorites: l.favoritesCount, size: 11.5),
              ]),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: T.muted),
              onSelected: (v) => switch (v) {
                'edit' => onEdit(),
                'toggle' => onToggle?.call(),
                'publish' => onPublish?.call(),
                _ => onDelete(),
              },
              itemBuilder: (_) => [
                if (onPublish != null) PopupMenuItem(value: 'publish', child: Text(context.l10n.publish)),
                PopupMenuItem(value: 'edit', child: Text(context.l10n.edit)),
                if (onToggle != null)
                  PopupMenuItem(value: 'toggle', child: Text(l.isActive ? context.l10n.unpublish : context.l10n.republish)),
                PopupMenuItem(value: 'delete', child: Text(context.l10n.delete, style: const TextStyle(color: T.favorite))),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet();

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final Session session = context.read<Session>();
  late final _name = TextEditingController(text: session.user?.name ?? '');
  late final _phone = TextEditingController(text: maskRuPhone(nationalDigits(session.user?.phone)));
  late int? _cityId = session.user?.city?.id;
  late String? _cityName = session.user?.city?.name;
  bool _busy = false;

  Future<void> _save() async {
    final phone = toCanonicalPhone(_phone.text);
    if (phone.isNotEmpty && !isCompleteRuPhone(phone)) {
      showInfo(context, context.l10n.enterFullPhone);
      return;
    }
    setState(() => _busy = true);
    try {
      session.setUser(await session.api.updateMe(name: _name.text.trim(), phone: phone, cityId: _cityId));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.profile, style: T.h2),
              const SizedBox(height: 14),
              Labeled(context.l10n.name, TextField(controller: _name, decoration: InputDecoration(hintText: context.l10n.nameHint))),
              Labeled(
                context.l10n.phone,
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [RuPhoneFormatter()],
                  decoration: const InputDecoration(hintText: ruPhoneHint),
                ),
              ),
              Labeled(
                context.l10n.city,
                SelectField(
                  value: _cityName,
                  hint: context.l10n.chooseCity,
                  onTap: () async {
                    final c = await pickCity(context, session.api, allowAll: false);
                    if (c != null) {
                      setState(() {
                        _cityId = c.id;
                        _cityName = c.name;
                      });
                    }
                  },
                ),
              ),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(context.l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
