import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../l10n/l10n.dart';

/// Все категории плитками — как страница /categories на сайте.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, this.initial, required this.onSelect, this.category360, this.onSelect360});
  final List<Category>? initial;
  final ValueChanged<Category> onSelect;
  /// «Объявления 360°» — всегда первая плитка (в полном списке показывается и при скрытии с главной).
  final Category360? category360;
  final VoidCallback? onSelect360;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late List<Category>? _items = widget.initial;
  late Category360? _cat360 = widget.category360;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (_items == null || _cat360 == null) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final api = context.read<Session>().api;
      Category360? cat360;
      try {
        cat360 = await api.category360();
      } catch (_) {}
      final items = await api.categories();
      if (mounted) {
        setState(() {
          _items = items;
          _cat360 = cat360;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final has360 = _cat360 != null && widget.onSelect360 != null;
    final offset = has360 && items != null ? 1 : 0;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.allCategories)),
      body: _error != null
          ? Padding(padding: const EdgeInsets.all(14), child: ErrorBox(error: _error!, onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 92,
                ),
                itemCount: items == null ? 8 : items.length + offset,
                itemBuilder: (_, i) {
                  if (items == null) return const Skeleton();
                  if (offset == 1 && i == 0) {
                    return Category360Card(category: _cat360!, width: null, onTap: widget.onSelect360!);
                  }
                  final c = items[i - offset];
                  return CategoryCard(
                    category: c,
                    width: null,
                    onTap: () => widget.onSelect(c),
                  );
                },
              ),
            ),
    );
  }
}

/// Карточка категории — как .cat-card в CategoriesGrid.tsx.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category, required this.onTap, this.width = 150});
  final Category category;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: T.cardDecoration(shadow: T.shadowXs),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -6,
                bottom: -6,
                width: 72,
                height: 72,
                child: category.imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: NetImage(category.imageUrl, iconSize: 24),
                      )
                    : Container(
                        decoration: BoxDecoration(color: T.brandLight, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.grid_view_rounded, color: T.brand, size: 28),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: 118,
                  child: Text(category.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3, color: T.text)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Плитка «Объявления 360°» — как .cat-card-360 в CategoriesGrid.tsx.
class Category360Card extends StatelessWidget {
  const Category360Card({super.key, required this.category, required this.onTap, this.width = 150});
  final Category360 category;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [T.brandLight, Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(T.rLg),
        border: Border.all(color: T.brand),
        boxShadow: T.shadowXs,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -6,
                bottom: -6,
                width: 72,
                height: 72,
                child: category.imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: NetImage(category.imageUrl, iconSize: 24),
                      )
                    : Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: T.brand, borderRadius: BorderRadius.circular(12)),
                        child: const Text('360°',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: 118,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n.cat360Title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3, color: T.text)),
                      if (category.count > 0)
                        Text(context.l10n.foundCount(category.count), style: const TextStyle(fontSize: 11.5, color: T.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
