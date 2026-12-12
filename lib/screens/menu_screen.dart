import 'dart:async';

import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/app_scope.dart';
import '../widgets/empty_state.dart';
import '../widgets/menu_item_card.dart';
import '../widgets/offer_card.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status.dart';
import 'item_sheet.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final List<StreamSubscription<dynamic>> _subs = <StreamSubscription<dynamic>>[];
  final TextEditingController _search = TextEditingController();

  List<Category>? _categories;
  List<MenuItem>? _items;
  List<Offer> _offers = <Offer>[];
  RestaurantSettings _settings = const RestaurantSettings();
  String _selectedCategory = 'all';
  String _query = '';
  Object? _error;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final Repository repo = AppScope.repoOf(context);
    setState(() => _error = null);
    _subs.add(repo.categories().listen(
      (List<Category> value) => setState(() => _categories = value),
      onError: (Object e) => setState(() => _error = e),
    ));
    _subs.add(repo.menuItems().listen(
      (List<MenuItem> value) => setState(() => _items = value),
      onError: (Object e) => setState(() => _error = e),
    ));
    _subs.add(repo.offers().listen(
      (List<Offer> value) => setState(() => _offers = value),
      onError: (Object _) {},
    ));
    _subs.add(repo.settings().listen(
      (RestaurantSettings value) => setState(() => _settings = value),
      onError: (Object _) {},
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The home tab can ask for a specific category before this tab is shown.
    final String wanted = AppScope.of(context).menuCategory;
    if (wanted != _selectedCategory) {
      setState(() => _selectedCategory = wanted);
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<dynamic> sub in _subs) {
      sub.cancel();
    }
    _search.dispose();
    super.dispose();
  }

  List<MenuItem> get _filtered {
    final List<MenuItem> all = _items ?? <MenuItem>[];
    final String q = _query.trim().toLowerCase();
    return all.where((MenuItem item) {
      final bool inCategory = _selectedCategory == 'all' || item.categoryId == _selectedCategory;
      if (!inCategory) return false;
      if (q.isEmpty) return true;
      return item.nameAr.toLowerCase().contains(q) ||
          item.nameEn.toLowerCase().contains(q) ||
          item.descriptionAr.toLowerCase().contains(q) ||
          item.descriptionEn.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final bool loading = _items == null && _error == null;
    final List<MenuItem> items = _filtered;
    final List<MenuItem> popular =
        (_items ?? <MenuItem>[]).where((MenuItem i) => i.isPopular).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.gold,
        backgroundColor: AppColors.surface,
        onRefresh: () async {
          for (final StreamSubscription<dynamic> sub in _subs) {
            await sub.cancel();
          }
          _subs.clear();
          _subscribe();
          await Future<void>.delayed(const Duration(milliseconds: 400));
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverToBoxAdapter(child: _header(context)),
            if (_offers.isNotEmpty) ...<Widget>[
              SliverToBoxAdapter(
                child: SectionHeader(title: context.t('offers')),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 158,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Space.x5),
                    itemCount: _offers.length,
                    itemBuilder: (BuildContext context, int index) => OfferCard(
                      offer: _offers[index],
                      onTap: () => _showOffer(context, _offers[index]),
                    ),
                  ),
                ),
              ),
            ],
            if (popular.isNotEmpty && _selectedCategory == 'all' && _query.isEmpty) ...<Widget>[
              SliverToBoxAdapter(child: SectionHeader(title: context.t('popular'))),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 108,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Space.x5),
                    itemCount: popular.length,
                    itemBuilder: (BuildContext context, int index) =>
                        _PopularTile(item: popular[index]),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: SectionHeader(
                title: context.t('menu'),
                trailing: loading
                    ? null
                    : Text(
                        '${items.length}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
              ),
            ),
            if (_categories != null)
              SliverToBoxAdapter(child: _categoryRow(context, _categories!)),
            if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  title: context.t('error_title'),
                  body: context.t('error_body'),
                  retryLabel: context.t('retry'),
                  onRetry: () {
                    for (final StreamSubscription<dynamic> sub in _subs) {
                      sub.cancel();
                    }
                    _subs.clear();
                    setState(() {
                      _items = null;
                      _categories = null;
                    });
                    _subscribe();
                  },
                ),
              )
            else
              SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  child: loading
                      ? const MenuGridSkeleton(key: ValueKey<String>('skeleton'))
                      : items.isEmpty
                          ? EmptyState(
                              key: const ValueKey<String>('empty'),
                              icon: _query.isEmpty
                                  ? Icons.restaurant_menu_rounded
                                  : Icons.search_off_rounded,
                              title: context.t(
                                  _query.isEmpty ? 'empty_menu_title' : 'search_empty_title'),
                              body: context.t(
                                  _query.isEmpty ? 'empty_menu_body' : 'search_empty_body'),
                            )
                          : GridView.builder(
                              key: const ValueKey<String>('grid'),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                  Space.x5, 0, Space.x5, Space.x8),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: Space.x3,
                                crossAxisSpacing: Space.x3,
                                childAspectRatio: 0.60,
                              ),
                              itemCount: items.length,
                              itemBuilder: (BuildContext context, int index) {
                                final MenuItem item = items[index];
                                return MenuItemCard(
                                  item: item,
                                  currency: context.t('currency'),
                                  quantity: state.quantityOf(item.id),
                                  onTap: () => showItemSheet(context, item),
                                  onAdd: () {
                                    state.add(item);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            '${context.t('item_added')} · ${item.name(context.isArabic)}'),
                                        duration: const Duration(milliseconds: 1400),
                                      ),
                                    );
                                  },
                                  onQuantity: (int value) =>
                                      state.setQuantity(item.id, value),
                                );
                              },
                            ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showOffer(BuildContext context, Offer offer) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(Space.x5),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(offer.title(context.isArabic), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.x2),
            Text(offer.subtitle(context.isArabic), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Space.x5),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x3, Space.x5, 0),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                ),
                child: ClipOval(child: Image.asset('assets/brand/logo.png', fit: BoxFit.cover)),
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('app_name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(
                      AppConfig.brandLatin,
                      style: text.labelSmall?.copyWith(letterSpacing: 2.2, fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.lg),
            child: Stack(
              children: <Widget>[
                Image.asset('assets/images/hero.jpg', height: 212, width: double.infinity, fit: BoxFit.cover),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: <Color>[
                          AppColors.bg.withValues(alpha: 0.92),
                          AppColors.bg.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Space.x4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Pill(
                            label: _settings.isOpen ? context.t('open_now') : context.t('closed_now'),
                            icon: Icons.circle,
                            color: _settings.isOpen ? AppColors.success : AppColors.danger,
                          ),
                          const Spacer(),
                          if (AppScope.repoOf(context).isDemo)
                            Pill(
                              label: context.t('demo_badge'),
                              icon: Icons.science_outlined,
                              color: AppColors.gold,
                            ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            width: 232,
                            child: Text(
                              context.t('tagline'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleLarge?.copyWith(fontSize: 17.5, height: 1.35),
                            ),
                          ),
                          const SizedBox(height: Space.x2),
                          Row(
                            children: <Widget>[
                              const Icon(Icons.delivery_dining_rounded, size: 15, color: AppColors.gold),
                              const SizedBox(width: 5),
                              Text(
                                '${context.t('delivery_time')} · ${_settings.deliveryMinutes} ${context.t('minutes')}',
                                style: text.bodySmall?.copyWith(fontSize: 11.5, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, 0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (String value) => setState(() => _query = value),
                  style: text.bodyLarge,
                  cursorColor: AppColors.gold,
                  decoration: InputDecoration(
                    hintText: context.t('search_hint'),
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded, size: 19, color: AppColors.textFaint),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 17, color: AppColors.textFaint),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x2),
      ],
    );
  }

  Widget _categoryRow(BuildContext context, List<Category> categories) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.x5),
        children: <Widget>[
          _chip(context, 'all', context.t('all')),
          ...categories.map((Category c) => _chip(context, c.id, c.name(context.isArabic))),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String id, String label) {
    final bool selected = _selectedCategory == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: Space.x2),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: Space.x4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.gold : AppColors.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: selected ? AppColors.gold : AppColors.stroke),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PopularTile extends StatelessWidget {
  const _PopularTile({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showItemSheet(context, item),
      child: Container(
        width: 216,
        margin: const EdgeInsetsDirectional.only(end: Space.x3),
        padding: const EdgeInsets.all(Space.x2 + 2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: AppColors.strokeSoft),
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.sm),
              child: SizedBox(
                width: 74,
                height: 74,
                child: Image.asset(
                  item.image ?? '',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceAlt),
                ),
              ),
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    item.name(context.isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    Fmt.price(item.price, context.t('currency')),
                    style: const TextStyle(color: AppColors.gold, fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
