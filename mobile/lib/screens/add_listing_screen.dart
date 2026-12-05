import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pickers.dart';
import 'capture360/interior_capture_screen.dart';
import 'capture360/interior_review_screen.dart';
import 'capture360/spin_capture_screen.dart';
import 'capture360/spin_review_screen.dart';
import 'capture360/upload360.dart';
import '../l10n/l10n.dart';

/// Создание/редактирование объявления — как app/add и app/edit.
/// Возвращает `true` через Navigator.pop, если объявление сохранено.
class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key, this.editing});
  final Listing? editing;

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  late final Api api = context.read<Session>().api;
  Listing? get _e => widget.editing;

  /// Редактируется черновик — доступны «Опубликовать» и «Сохранить черновик».
  bool get _editingDraft => _e?.isDraft == true;

  // Пустой черновик сохраняется с названием-заглушкой «Черновик» — в форме его не показываем.
  late final _title = TextEditingController(text: _editingDraft && _e!.title == 'Черновик' ? '' : _e?.title ?? '');
  late final _description = TextEditingController(text: _e?.description.trim() ?? '');
  late final _price = TextEditingController(text: _e == null || _e!.price == 0 ? '' : _e!.price.round().toString());
  late final _carYear = TextEditingController(text: _e?.carYear?.toString() ?? '');

  late int? _categoryId = _e?.category?.id;
  late String? _categoryName = _e?.category?.name;
  late bool _hasCarFilter = _e?.categoryHasCarFilter ?? false;
  late bool _isTransport = _e?.isTransport ?? false;
  late bool _isRealEstate = _e?.isRealEstate ?? false;
  late int? _cityId = _e?.city?.id ?? context.read<Session>().user?.city?.id;
  late String? _cityName = _e?.city?.name ?? context.read<Session>().user?.city?.name;
  late int? _carMakeId = _e?.carMakeId;
  late String? _carMakeName = _e?.carMake?.name;
  late int? _carModelId = _e?.carModelId;
  late String? _carModelName = _e?.carModel?.name;

  List<CategoryField> _fields = [];
  late final Map<String, Object?> _attrs = {
    for (final a in _e?.attributes ?? <ListingAttribute>[]) '${a.fieldId}': a.raw,
  };
  final Map<int, TextEditingController> _attrControllers = {};

  late final List<ListingImage> _existing = [...?_e?.images];
  final List<XFile> _newFiles = [];

  /// Снятые, но ещё не отправленные 360°-обзор и салон: загружаются после сохранения объявления.
  List<String>? _spinFrames;
  List<InteriorShot>? _interiorShots;

  /// Объявление уже создано, но загрузка медиа прервалась: повторное нажатие не создаёт дубль.
  int? _createdId;
  bool _coverUploaded = false;

  bool _busy = false;
  String? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_categoryId != null) _loadFields(_categoryId!);
  }

  Future<void> _loadFields(int categoryId) async {
    try {
      final fields = await api.categoryFields(categoryId);
      if (mounted) setState(() => _fields = fields.where((f) => f.showInForm).toList());
    } catch (_) {
      if (mounted) setState(() => _fields = []);
    }
  }

  bool get _canPublish =>
      _title.text.trim().length >= 3 &&
      (int.tryParse(_price.text) ?? 0) > 0 &&
      _description.text.trim().length >= 10 &&
      _categoryId != null;

  bool get _canDraft =>
      _title.text.trim().isNotEmpty || _description.text.trim().isNotEmpty || (int.tryParse(_price.text) ?? 0) > 0;

  Map<String, dynamic> _payload() {
    final attributes = <String, Object?>{};
    for (final f in _fields) {
      final v = _attrs['${f.id}'];
      if (v == null || (v is String && v.isEmpty) || (v is List && v.isEmpty)) continue;
      attributes['${f.id}'] = v;
    }
    return {
      'title': _title.text.trim().isEmpty ? 'Черновик' : _title.text.trim(),
      'description': _description.text.trim().isEmpty ? ' ' : _description.text.trim(),
      'price': int.tryParse(_price.text) ?? 0,
      if (_categoryId != null) 'categoryId': _categoryId,
      if (_cityId != null) 'cityId': _cityId,
      if (_hasCarFilter && _carMakeId != null) 'carMakeId': _carMakeId,
      if (_hasCarFilter && _carModelId != null) 'carModelId': _carModelId,
      if (_hasCarFilter && int.tryParse(_carYear.text) != null) 'carYear': int.parse(_carYear.text),
      'attributes': attributes,
    };
  }

  /// [draft] — сохранить как черновик (мягкая проверка). Иначе — опубликовать / сохранить изменения.
  Future<void> _submit({bool draft = false}) async {
    if (_busy) return;
    if (!draft && !_canPublish) {
      setState(() => _error = context.l10n.fillRequired);
      return;
    }
    if (draft && !_canDraft) {
      setState(() => _error = context.l10n.fillSomething);
      return;
    }
    for (final f in _fields.where((f) => f.required)) {
      final v = _attrs['${f.id}'];
      if (!draft && (v == null || (v is String && v.isEmpty) || (v is List && v.isEmpty))) {
        setState(() => _error = context.l10n.fillField(f.label));
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = context.l10n.savingListing;
    });
    final publishing = !draft && (_e == null || _editingDraft);
    try {
      final payload = _payload();
      final int id;
      final existingId = _e?.id ?? _createdId;
      if (existingId == null) {
        // Как на сайте: без категории черновик падает в категорию 1.
        payload['categoryId'] ??= 1;
        final created = await api.createListing({...payload, 'status': draft ? 'DRAFT' : 'PUBLISHED'});
        id = _createdId = created.id;
      } else {
        await api.updateListing(existingId, {
          ...payload,
          if (_editingDraft || _createdId != null) 'status': draft ? 'DRAFT' : 'PUBLISHED',
        });
        id = existingId;
      }
      final hasCover = _coverUploaded || _existing.any((i) => i.isImage);
      final total = _newFiles.length;
      for (var i = 0; _newFiles.isNotEmpty; i++) {
        setState(() => _progress = context.l10n.uploadingPhoto(i + 1, total));
        await api.uploadListingMedia(id, _newFiles.first.path, cover: !hasCover && i == 0);
        _coverUploaded = true;
        setState(() => _newFiles.removeAt(0));
      }
      final spin = _spinFrames;
      if (spin != null) {
        setState(() => _progress = context.l10n.uploadingSpin);
        await uploadSpin(api, id, spin, onProgress: (n) {
          if (mounted) setState(() => _progress = context.l10n.uploadingSpinProgress(n, spin.length));
        });
        setState(() => _spinFrames = null);
      }
      final interior = _interiorShots;
      if (interior != null) {
        setState(() => _progress = context.l10n.uploadingInterior);
        await uploadInterior(api, id, interior, onProgress: (n) {
          if (mounted) setState(() => _progress = context.l10n.uploadingInteriorProgress(n, interior.length));
        });
        setState(() => _interiorShots = null);
      }
      if (!mounted) return;
      final msg = draft
          ? context.l10n.draftSaved
          : publishing
              ? context.l10n.listingPublished
              : context.l10n.changesSaved;
      showInfo(context, interior != null ? context.l10n.withInteriorStitching(msg) : msg);
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = e is ApiException ? e.message : '$e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _addPhotos(ImageSource source) async {
    final picker = ImagePicker();
    final total = _existing.length + _newFiles.length;
    if (total >= 10) {
      showInfo(context, context.l10n.max10Files);
      return;
    }
    List<XFile> picked;
    if (source == ImageSource.camera) {
      final f = await picker.pickImage(source: source, maxWidth: 1920, maxHeight: 1920, imageQuality: 85);
      picked = f == null ? [] : [f];
    } else {
      picked = await picker.pickMultiImage(maxWidth: 1920, maxHeight: 1920, imageQuality: 85, limit: 10 - total);
    }
    if (picked.isEmpty) return;
    setState(() => _newFiles.addAll(picked.take(10 - total)));
  }

  /// Съёмка 360°-обзора до сохранения: кадры остаются на телефоне и уйдут вместе с объявлением.
  Future<void> _captureSpin() async {
    final nav = Navigator.of(context);
    while (true) {
      final frames = await nav.push<List<String>>(
        MaterialPageRoute(builder: (_) => const SpinCaptureScreen(), fullscreenDialog: true),
      );
      if (frames == null || frames.isEmpty || !mounted) return;
      final result = await nav.push<SpinReviewResult>(
        MaterialPageRoute(builder: (_) => SpinReviewScreen(frames: frames)),
      );
      if (result == SpinReviewResult.accepted) {
        if (mounted) setState(() => _spinFrames = frames);
        return;
      }
      if (result != SpinReviewResult.retake) return;
    }
  }

  /// Съёмка салона 360° до сохранения: склейка запустится после сохранения объявления.
  Future<void> _captureInterior() async {
    final nav = Navigator.of(context);
    while (true) {
      final shots = await nav.push<List<InteriorShot>>(
        MaterialPageRoute(builder: (_) => const InteriorCaptureScreen(), fullscreenDialog: true),
      );
      if (shots == null || shots.isEmpty || !mounted) return;
      final result = await nav.push<SpinReviewResult>(
        MaterialPageRoute(builder: (_) => InteriorReviewScreen(shots: shots)),
      );
      if (result == SpinReviewResult.accepted) {
        if (mounted) setState(() => _interiorShots = shots);
        return;
      }
      if (result != SpinReviewResult.retake) return;
    }
  }

  Future<void> _removeExisting(ListingImage img) async {
    try {
      await api.deleteListingMedia(_e!.id, img.id);
      setState(() => _existing.remove(img));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = _e != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? context.l10n.editing : context.l10n.newListing)),
      body: AbsorbPointer(
        absorbing: _busy,
        child: SafeArea(
          top: false,
          child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
          children: [
            _section(context.l10n.basics, [
              Labeled(
                context.l10n.categoryRequired,
                SelectField(
                  value: _categoryName,
                  hint: context.l10n.chooseCategory,
                  onTap: () async {
                    final o = await pickCategory(context, api);
                    if (o == null) return;
                    setState(() {
                      _categoryId = o.category.id;
                      _categoryName = o.category.name;
                      _hasCarFilter = o.category.hasCarFilter;
                      _isTransport = o.category.isTransport;
                      _isRealEstate = isRealEstateTemplateKey(o.category.templateKey);
                      if (!_isTransport) _interiorShots = null;
                      _fields = [];
                      _attrs.clear();
                      _attrControllers.clear();
                    });
                    _loadFields(o.category.id);
                  },
                ),
              ),
              Labeled(
                context.l10n.titleRequired,
                TextField(
                  controller: _title,
                  maxLength: 120,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(hintText: context.l10n.titleHint, counterText: ''),
                ),
              ),
              Labeled(
                context.l10n.descriptionRequired,
                TextField(
                  controller: _description,
                  minLines: 5,
                  maxLines: 12,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(hintText: context.l10n.descriptionHint),
                ),
              ),
              Labeled(
                context.l10n.priceRequired,
                TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: '0'),
                ),
              ),
              Labeled(
                context.l10n.city,
                SelectField(
                  value: _cityName,
                  hint: context.l10n.chooseCity,
                  onTap: () async {
                    final c = await pickCity(context, api, allowAll: false);
                    if (c != null) {
                      setState(() {
                        _cityId = c.id;
                        _cityName = c.name;
                      });
                    }
                  },
                ),
              ),
            ]),
            if (_hasCarFilter) _carSection(),
            if (_fields.isNotEmpty) _section(context.l10n.specs, [for (final f in _fields) _attrField(f)]),
            _photosSection(),
            _media360Section(),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0x14EF4444),
                  borderRadius: BorderRadius.circular(T.rSm),
                  border: Border.all(color: const Color(0x33EF4444)),
                ),
                child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
              ),
            FilledButton(
              onPressed: _busy ? null : () => _submit(),
              child: _busy
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      const SizedBox(width: 10),
                      Text(_progress ?? ''),
                    ])
                  : Text(editing && !_editingDraft ? context.l10n.saveChanges : context.l10n.publish),
            ),
            if (!editing || _editingDraft) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : () => _submit(draft: true),
                child: Text(context.l10n.saveDraft),
              ),
            ],
          ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        decoration: T.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );

  Widget _carSection() => _section(context.l10n.car, [
        Labeled(
          context.l10n.carMake,
          SelectField(
            value: _carMakeName,
            hint: context.l10n.chooseMake,
            onTap: () async {
              final m = await pickCarMake(context, api);
              if (m == null) return;
              setState(() {
                _carMakeId = m.id;
                _carMakeName = m.name;
                _carModelId = null;
                _carModelName = null;
              });
            },
            onClear: () => setState(() {
              _carMakeId = _carModelId = null;
              _carMakeName = _carModelName = null;
            }),
          ),
        ),
        if (_carMakeId != null)
          Labeled(
            context.l10n.carModel,
            SelectField(
              value: _carModelName,
              hint: context.l10n.chooseModel,
              onTap: () async {
                final m = await pickCarModel(context, api, _carMakeId!);
                if (m == null) return;
                setState(() {
                  _carModelId = m.id;
                  _carModelName = m.name;
                });
              },
              onClear: () => setState(() {
                _carModelId = null;
                _carModelName = null;
              }),
            ),
          ),
        Labeled(
          context.l10n.yearOfManufacture,
          TextField(
            controller: _carYear,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            decoration: InputDecoration(hintText: context.l10n.yearHint),
          ),
        ),
      ]);

  /// Динамические поля категории — как DynamicCategoryFields.tsx.
  Widget _attrField(CategoryField f) {
    final key = '${f.id}';
    final label = '${f.label}${f.unit != null ? ', ${f.unit}' : ''}${f.required ? ' *' : ''}';
    final value = _attrs[key];
    switch (f.type) {
      case 'SELECT':
      case 'BOOLEAN':
        // Значения остаются русскими (как в БД), подписи — на языке интерфейса
        final options = f.type == 'BOOLEAN' ? ['Да', 'Нет'] : f.options;
        String optionText(String o) =>
            f.type == 'BOOLEAN' ? (o == 'Да' ? context.l10n.yes : context.l10n.no) : f.optionLabel(o);
        final display = f.type == 'BOOLEAN' ? (value == null ? null : (value == true ? 'Да' : 'Нет')) : value as String?;
        return Labeled(
          label,
          DropdownButtonFormField<String>(
            initialValue: options.contains(display) ? display : null,
            isExpanded: true,
            hint: Text(context.l10n.chooseValue, style: const TextStyle(color: T.mutedLight, fontSize: 14)),
            items: [for (final o in options) DropdownMenuItem(value: o, child: Text(optionText(o)))],
            onChanged: (v) => setState(() => _attrs[key] = f.type == 'BOOLEAN' ? v == 'Да' : v),
          ),
        );
      case 'MULTISELECT':
        final selected = (value as List?)?.cast<String>() ?? <String>[];
        return Labeled(
          label,
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final o in f.options)
              FilterChip(
                label: Text(f.optionLabel(o)),
                selected: selected.contains(o),
                selectedColor: T.brandLight,
                checkmarkColor: T.brand,
                side: const BorderSide(color: T.line),
                onSelected: (on) => setState(() {
                  final next = [...selected];
                  on ? next.add(o) : next.remove(o);
                  _attrs[key] = next;
                }),
              ),
          ]),
        );
      default:
        final c = _attrControllers.putIfAbsent(f.id, () => TextEditingController(text: value?.toString() ?? ''));
        final isNumber = f.type == 'NUMBER';
        return Labeled(
          label,
          TextField(
            controller: c,
            keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            onChanged: (v) => _attrs[key] = isNumber ? (v.isEmpty ? null : num.tryParse(v.replaceAll(',', '.'))) : v,
          ),
        );
    }
  }

  Widget _photosSection() {
    Widget tile({required Widget child, required VoidCallback onRemove, bool cover = false}) => Stack(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(T.rSm),
            child: SizedBox(width: 92, height: 92, child: child),
          ),
          if (cover)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: T.brand, borderRadius: BorderRadius.circular(999)),
                child: Text(context.l10n.cover, style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600)),
              ),
            ),
          Positioned(
            right: 4,
            top: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Color(0xCC111827), shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ]);

    final coverExisting = _existing.where((i) => i.isImage).firstOrNull;
    final cover = _existing.firstWhere((i) => i.isImage && i.isCover, orElse: () => coverExisting ?? _dummy);
    return _section(context.l10n.photos, [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final img in _existing)
          tile(
            child: img.isImage
                ? NetImage(img.url, iconSize: 20)
                : const ColoredBox(color: Color(0xFF111827), child: Icon(Icons.videocam, color: Colors.white)),
            cover: identical(img, cover),
            onRemove: () => _removeExisting(img),
          ),
        for (var i = 0; i < _newFiles.length; i++)
          tile(
            child: Image.file(File(_newFiles[i].path), fit: BoxFit.cover),
            cover: coverExisting == null && i == 0,
            onRemove: () => setState(() => _newFiles.removeAt(i)),
          ),
        _addTile(Icons.add_photo_alternate_outlined, context.l10n.gallery, () => _addPhotos(ImageSource.gallery)),
        _addTile(Icons.photo_camera_outlined, context.l10n.camera, () => _addPhotos(ImageSource.camera)),
      ]),
      const SizedBox(height: 10),
      Text(context.l10n.photosHint, style: T.mutedText.copyWith(fontSize: 12)),
      const SizedBox(height: 12),
    ]);
  }

  Widget _media360Section() {
    final e = _e;
    final spinFrames = _spinFrames;
    final interiorShots = _interiorShots;
    return _section(context.l10n.spin360, [
      Text(
        _isTransport
            ? context.l10n.spinHintCar
            : context.l10n.spinHintItem,
        style: T.mutedText.copyWith(fontSize: 12.5, height: 1.35),
      ),
      const SizedBox(height: 12),
      _media360Row(
        icon: Icons.threesixty_rounded,
        title: context.l10n.spin360,
        status: spinFrames != null
            ? context.l10n.spinFramesPending(spinFrames.length)
            : (e?.has360 == true ? context.l10n.alreadyInListing : null),
        actionLabel: spinFrames != null || e?.has360 == true ? context.l10n.reshoot : context.l10n.shootSpin,
        onAction: _captureSpin,
        onRemove: spinFrames == null ? null : () => setState(() => _spinFrames = null),
      ),
      if (_isTransport) ...[
        const SizedBox(height: 10),
        _media360Row(
          icon: Icons.panorama_photosphere,
          title: context.l10n.interior360,
          status: interiorShots != null
              ? context.l10n.interiorShotsPending(interiorShots.length)
              : (e?.hasInterior == true ? context.l10n.alreadyInListing : null),
          actionLabel: interiorShots != null || e?.hasInterior == true ? context.l10n.reshoot : context.l10n.shootInterior,
          onAction: _captureInterior,
          onRemove: interiorShots == null ? null : () => setState(() => _interiorShots = null),
        ),
      ],
      if (_isRealEstate) ...[
        const SizedBox(height: 10),
        Text(context.l10n.tourAfterSave, style: T.mutedText.copyWith(fontSize: 12.5)),
      ],
      const SizedBox(height: 12),
    ]);
  }

  Widget _media360Row({
    required IconData icon,
    required String title,
    required String? status,
    required String actionLabel,
    required VoidCallback onAction,
    VoidCallback? onRemove,
  }) {
    final done = status != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: done ? T.brandLight : T.bg,
        borderRadius: BorderRadius.circular(T.rSm),
        border: Border.all(color: done ? const Color(0x332563EB) : T.line),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(done ? Icons.check_circle : icon, color: T.brand),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            if (status != null) ...[
              const SizedBox(height: 2),
              Text(status, style: T.mutedText.copyWith(fontSize: 12)),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: Text(actionLabel),
            ),
          ]),
        ),
        if (onRemove != null)
          IconButton(
            onPressed: onRemove,
            tooltip: context.l10n.remove,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18, color: T.muted),
          ),
      ]),
    );
  }

  Widget _addTile(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(T.rSm),
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: T.brandLight,
            borderRadius: BorderRadius.circular(T.rSm),
            border: Border.all(color: const Color(0x332563EB)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: T.brand),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: T.brand, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

final _dummy = ListingImage.fromJson(const {'id': -1, 'url': '', 'type': 'none'});
