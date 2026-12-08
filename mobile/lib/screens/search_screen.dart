import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pickers.dart';
import '../l10n/l10n.dart';

/// Поиск и фильтры — как app/search/SearchClient.tsx.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.initial});
  final ListingFilter initial;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late ListingFilter _f = widget.initial.copy();
  late final _q = TextEditingController(text: widget.initial.search);
  List<Listing>? _items;
  Object? _error;
  String? _correction;
  int _seq = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<Session>().api;
    final seq = ++_seq;
    setState(() {
      _error = null;
      _correction = null;
    });
    try {
      final items = await api.listings(_f);
      String? correction;
      if (items.isEmpty && _f.search.trim().isNotEmpty) {
        try {
          correction = (await api.fuzzy(_f.search.trim()))['correction'] as String?;
        } catch (_) {}
      }
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = items;
        _correction = correction;
      });
    } catch (e) {
      if (mounted && seq == _seq) setState(() => _error = e);
    }
  }

  void _onQueryChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _f.search = v;
      _load();
    });
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<ListingFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: T.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(T.rXl))),
      builder: (_) => FiltersSheet(filter: _f.copy()),
    );
    if (result != null) {
      setState(() => _f = result..search = _q.text);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _f.activeCount;
    return Scaffold(
      body: Column(
        children: [
          GlassBar(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 14, 10),
              child: Row(children: [
                const BackButton(),
                Expanded(
                  child: TextField(
                    controller: _q,
                    autofocus: widget.initial.search.isEmpty && widget.initial.categoryId == null && !widget.initial.section360,
                    textInputAction: TextInputAction.search,
                    onChanged: _onQueryChanged,
                    onSubmitted: (v) {
                      _debounce?.cancel();
                      _f.search = v;
                      _load();
                    },
                    decoration: InputDecoration(hintText: context.l10n.searchHint, prefixIcon: const Icon(Icons.search, size: 20)),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: T.brand,
                  child: IconButton.outlined(
                    onPressed: _openFilters,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: T.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(T.rSm)),
                    ),
                    icon: const Icon(Icons.tune_rounded, color: T.text),
                  ),
                ),
              ]),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                    sliver: SliverToBoxAdapter(child: _chips()),
                  ),
                  ..._results(),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chips() {
    final chips = <Widget>[];
    void add(String label, VoidCallback onClear) => chips.add(InputChip(
          label: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: T.brand)),
          backgroundColor: T.brandLight,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          deleteIconColor: T.brand,
          onDeleted: () {
            setState(onClear);
            _load();
          },
        ));
    if (_f.categoryName != null) {
      add(_f.categoryName!, () {
        _f
          ..categoryId = null
          ..categoryName = null
          ..categoryHasCarFilter = false
          ..carMakeId = null
          ..carMakeName = null
          ..carModelId = null
          ..carModelName = null;
      });
    }
    if (_f.cityName != null) add(_f.cityName!, () => _f..cityId = null..cityName = null);
    if (_f.minPrice != null || _f.maxPrice != null) {
      add('${_f.minPrice != null ? '${context.l10n.priceFrom('${_f.minPrice}')} ' : ''}${_f.maxPrice != null ? '${context.l10n.priceTo('${_f.maxPrice}')} ' : ''}₽',
          () => _f..minPrice = null..maxPrice = null);
    }
    final kind = kind360Label(context, _f.kind360);
    if (_f.section360 && kind != null) add(kind, () => _f.kind360 = null);
    if (_f.sort != 'relevance') add(sortLabel(context, _f.sort), () => _f.sort = 'relevance');
    if (_f.carMakeName != null) {
      add('${_f.carMakeName}${_f.carModelName != null ? ' ${_f.carModelName}' : ''}',
          () => _f..carMakeId = null..carMakeName = null..carModelId = null..carModelName = null);
    }
    final total = _items == null ? '' : context.l10n.foundCount(_items!.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_f.section360) ...[
          Text(context.l10n.cat360Title, style: T.h2),
          const SizedBox(height: 4),
          Text(context.l10n.cat360Subtitle, style: T.mutedText),
          const SizedBox(height: 10),
        ],
        if (chips.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: chips),
        if (chips.isNotEmpty) const SizedBox(height: 10),
        Text(total, style: T.mutedText),
        const SizedBox(height: 10),
      ],
    );
  }

  List<Widget> _results() {
    Widget pad(Widget sliver) => SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 14), sliver: sliver);
    if (_error != null) return [pad(SliverToBoxAdapter(child: ErrorBox(error: _error!, onRetry: _load)))];
    if (_items == null) {
      return [
        pad(SliverGrid(
          gridDelegate: listingGridDelegate,
          delegate: SliverChildBuilderDelegate((_, _) => const Skeleton(), childCount: 6),
        ))
      ];
    }
    if (_items!.isEmpty) {
      return [
        pad(SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: context.l10n.nothingFound,
            text: context.l10n.tryChangeQuery,
            action: _correction == null
                ? null
                : TextButton(
                    onPressed: () {
                      _q.text = _correction!;
                      _f.search = _correction!;
                      _load();
                    },
                    child: Text(context.l10n.didYouMean(_correction!)),
                  ),
          ),
        ))
      ];
    }
    return [pad(ListingGrid(items: _items!))];
  }
}

/// Нижний лист с фильтрами (сайдбар фильтров на сайте).
class FiltersSheet extends StatefulWidget {
  const FiltersSheet({super.key, required this.filter});
  final ListingFilter filter;

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  late final ListingFilter f = widget.filter;
  late final _min = TextEditingController(text: f.minPrice?.toString() ?? '');
  late final _max = TextEditingController(text: f.maxPrice?.toString() ?? '');
  late final _yFrom = TextEditingController(text: f.carYearFrom?.toString() ?? '');
  late final _yTo = TextEditingController(text: f.carYearTo?.toString() ?? '');

  int? _int(TextEditingController c) => int.tryParse(c.text.replaceAll(' ', ''));

  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(context.l10n.filters, style: T.h2)),
                TextButton(
                  onPressed: () => Navigator.pop(context, ListingFilter(section360: f.section360)),
                  child: Text(context.l10n.reset),
                ),
              ]),
              const SizedBox(height: 8),
              Labeled(
                context.l10n.category,
                SelectField(
                  value: f.categoryName,
                  hint: context.l10n.allCategories,
                  onTap: () async {
                    final o = await pickCategory(context, api);
                    if (o == null) return;
                    setState(() {
                      f
                        ..categoryId = o.category.id
                        ..categoryName = o.category.name
                        ..categoryHasCarFilter = o.category.hasCarFilter;
                      if (!o.category.hasCarFilter) {
                        f
                          ..carMakeId = null
                          ..carMakeName = null
                          ..carModelId = null
                          ..carModelName = null;
                      }
                    });
                  },
                  onClear: () => setState(() => f
                    ..categoryId = null
                    ..categoryName = null
                    ..categoryHasCarFilter = false),
                ),
              ),
              Labeled(
                context.l10n.city,
                SelectField(
                  value: f.cityName,
                  hint: context.l10n.allCities,
                  onTap: () async {
                    final c = await pickCity(context, api);
                    if (c == null) return;
                    setState(() {
                      f.cityId = c.id == 0 ? null : c.id;
                      f.cityName = c.id == 0 ? null : c.name;
                    });
                  },
                  onClear: () => setState(() => f
                    ..cityId = null
                    ..cityName = null),
                ),
              ),
              Labeled(
                context.l10n.priceRub,
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      decoration: InputDecoration(hintText: context.l10n.from),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      decoration: InputDecoration(hintText: context.l10n.to),
                    ),
                  ),
                ]),
              ),
              if (f.section360)
                Labeled(
                  context.l10n.cat360Kind,
                  _choices(
                    [null, 'spin', 'interior', 'tour'],
                    f.kind360,
                    (v) => kind360Label(context, v) ?? context.l10n.cat360KindAll,
                    (v) => setState(() => f.kind360 = v),
                  ),
                ),
              Labeled(
                context.l10n.sortBy,
                _choices(
                  const ['relevance', 'cheap', 'expensive', 'new'],
                  f.sort,
                  (v) => sortLabel(context, v!),
                  (v) => setState(() => f.sort = v!),
                ),
              ),
              if (!f.section360 && (f.categoryHasCarFilter || f.carMakeId != null)) ...[
                Labeled(
                  context.l10n.carMakeFull,
                  SelectField(
                    value: f.carMakeName,
                    hint: context.l10n.anyMake,
                    onTap: () async {
                      final m = await pickCarMake(context, api);
                      if (m == null) return;
                      setState(() => f
                        ..carMakeId = m.id
                        ..carMakeName = m.name
                        ..carModelId = null
                        ..carModelName = null);
                    },
                    onClear: () => setState(() => f
                      ..carMakeId = null
                      ..carMakeName = null
                      ..carModelId = null
                      ..carModelName = null),
                  ),
                ),
                if (f.carMakeId != null)
                  Labeled(
                    context.l10n.carModel,
                    SelectField(
                      value: f.carModelName,
                      hint: context.l10n.anyModel,
                      onTap: () async {
                        final m = await pickCarModel(context, api, f.carMakeId!);
                        if (m == null) return;
                        setState(() => f
                          ..carModelId = m.id
                          ..carModelName = m.name);
                      },
                      onClear: () => setState(() => f
                        ..carModelId = null
                        ..carModelName = null),
                    ),
                  ),
                Labeled(
                  context.l10n.yearOfManufacture,
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _yFrom,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        decoration: InputDecoration(hintText: context.l10n.yearFrom),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _yTo,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        decoration: InputDecoration(hintText: context.l10n.yearTo),
                      ),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 6),
              FilledButton(
                onPressed: () {
                  f
                    ..minPrice = _int(_min)
                    ..maxPrice = _int(_max)
                    ..carYearFrom = _int(_yFrom)
                    ..carYearTo = _int(_yTo);
                  Navigator.pop(context, f);
                },
                child: Text(context.l10n.showListings),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choices(List<String?> values, String? selected, String Function(String?) label, ValueChanged<String?> onSelect) =>
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final v in values)
            ChoiceChip(
              label: Text(label(v)),
              selected: v == selected,
              onSelected: (_) => onSelect(v),
            ),
        ],
      );
}

String? kind360Label(BuildContext context, String? kind) => switch (kind) {
      'spin' => context.l10n.cat360KindSpin,
      'interior' => context.l10n.cat360KindInterior,
      'tour' => context.l10n.cat360KindTour,
      _ => null,
    };

String sortLabel(BuildContext context, String sort) => switch (sort) {
      'cheap' => context.l10n.sortCheap,
      'expensive' => context.l10n.sortExpensive,
      'new' => context.l10n.sortNew,
      _ => context.l10n.sortRelevance,
    };
