import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/hero_slider.dart';
import '../widgets/pickers.dart';
import 'categories_screen.dart';
import 'search_screen.dart';
import '../l10n/l10n.dart';

/// Главная — как app/page.tsx в мобильной вёрстке: шапка с поиском, hero, категории, свежие.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category>? _categories;
  Category360? _cat360;
  List<Listing>? _fresh;
  Object? _error;
  final _q = TextEditingController();
  int? _cityId;
  String? _cityName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<Session>().api;
    setState(() => _error = null);
    try {
      Category360? cat360;
      try {
        cat360 = await api.category360();
      } catch (_) {}
      final cats = await api.categories();
      final fresh = await api.listings(ListingFilter(cityId: _cityId));
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _cat360 = cat360;
        _fresh = fresh.take(8).toList();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _search({Category? category}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SearchScreen(
        initial: ListingFilter(
          search: category == null ? _q.text : '',
          categoryId: category?.id,
          categoryName: category?.name,
          categoryHasCarFilter: category?.hasCarFilter ?? false,
          cityId: _cityId,
          cityName: _cityName,
        ),
      ),
    ));
  }

  /// Раздел «Объявления 360°» — все объявления с 360°-контентом.
  void _search360() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SearchScreen(
        initial: ListingFilter(section360: true, cityId: _cityId, cityName: _cityName),
      ),
    ));
  }

  void _openAllCategories() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CategoriesScreen(
        initial: _categories,
        onSelect: (c) => _search(category: c),
        category360: _cat360,
        onSelect360: _search360,
      ),
    ));
  }

  Future<void> _pickCity() async {
    final api = context.read<Session>().api;
    final city = await pickCity(context, api);
    if (city == null) return;
    setState(() {
      _cityId = city.id == 0 ? null : city.id;
      _cityName = city.id == 0 ? null : city.name;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GlassBar(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Column(
              children: [
                const SizedBox(height: 52, child: Align(alignment: Alignment.centerLeft, child: Logo())),
                Row(children: [
                  SizedBox(
                    width: 130,
                    child: OutlinedButton.icon(
                      onPressed: _pickCity,
                      icon: const Icon(Icons.place_outlined, size: 16),
                      label: Text(_cityName ?? context.l10n.allCities, maxLines: 1, overflow: TextOverflow.ellipsis),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerLeft,
                        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _q,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        hintText: context.l10n.searchHint,
                        suffixIcon: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Material(
                            color: T.brand,
                            borderRadius: BorderRadius.circular(T.rXs),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(T.rXs),
                              onTap: _search,
                              child: const SizedBox(width: 32, child: Icon(Icons.search, color: Colors.white, size: 17)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                  sliver: SliverToBoxAdapter(child: _hero()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 28, 14, 0),
                  sliver: SliverToBoxAdapter(
                    child: SectionTitle(
                      context.l10n.categories,
                      trailing: GestureDetector(
                        onTap: _openAllCategories,
                        child: Text(context.l10n.allCategories,
                            style: TextStyle(color: T.brand, fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _categoriesRow()),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(14, 28, 14, 0),
                  sliver: SliverToBoxAdapter(child: SectionTitle(context.l10n.freshListings)),
                ),
                if (_error != null)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverToBoxAdapter(child: ErrorBox(error: _error!, onRetry: _load)),
                  )
                else if (_fresh == null)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverGrid(
                      gridDelegate: listingGridDelegate,
                      delegate: SliverChildBuilderDelegate((_, _) => const Skeleton(), childCount: 4),
                    ),
                  )
                else if (_fresh!.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverToBoxAdapter(
                      child: EmptyState(icon: Icons.inbox_outlined, title: context.l10n.noListingsYet),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: ListingGrid(items: _fresh!),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 20, 14, 28),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: OutlinedButton(
                        onPressed: _search,
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28)),
                        child: Text(context.l10n.viewAllListings),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
      decoration: T.cardDecoration(radius: T.rXl),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x142563EB), Color(0x002563EB)]),
              ),
            ),
          ),
          HeroSlider(slides: [_heroMainSlide(), _hero360Slide()]),
        ],
      ),
    );
  }

  Widget _heroMainSlide() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Badge2(context.l10n.heroBadge),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: context.l10n.heroTitle1),
            TextSpan(text: context.l10n.heroTitle2, style: const TextStyle(color: T.brand)),
            TextSpan(text: context.l10n.heroTitle3),
          ]),
          style: T.h1,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.heroText,
          style: T.mutedText.copyWith(fontSize: 14, height: 1.6),
        ),
      ],
    );
  }

  /// Второй слайд: реклама объявлений с панорамой 360°.
  Widget _hero360Slide() {
    final benefits = [context.l10n.hero360Benefit1, context.l10n.hero360Benefit2];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 230),
            child: Car360Illustration(
              carUrl: context.read<Session>().api.media(findTransportImage(_categories)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: context.l10n.hero360Title1),
            const TextSpan(text: '360°', style: TextStyle(color: T.brand)),
            TextSpan(text: context.l10n.hero360Title2),
          ]),
          style: T.h1.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 8),
        for (final b in benefits)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 16, color: T.brand),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    b,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.mutedText.copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _categoriesRow() {
    final cats = _categories;
    // «Объявления 360°» — первая плитка, если не скрыта в админке
    final offset = cats != null && _cat360?.showOnHome == true ? 1 : 0;
    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: cats == null ? 4 : cats.length + offset,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          if (cats == null) return const SizedBox(width: 150, child: Skeleton());
          if (offset == 1 && i == 0) return Category360Card(category: _cat360!, onTap: _search360);
          final c = cats[i - offset];
          return CategoryCard(category: c, onTap: () => _search(category: c));
        },
      ),
    );
  }
}
