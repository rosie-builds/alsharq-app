import 'dart:async';

import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/app_scope.dart';
import '../widgets/active_order_strip.dart';
import '../widgets/app_image.dart';
import '../widgets/empty_state.dart';
import '../widgets/offer_card.dart';
import '../widgets/popular_dish_card.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status.dart';
import 'item_sheet.dart';
import 'order_detail_screen.dart';

/// First tab: offers, restaurant facts, quick categories and the most ordered
/// dishes — the "what is this place and what do I order" screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<StreamSubscription<dynamic>> _subs = <StreamSubscription<dynamic>>[];
  final PageController _offers = PageController(viewportFraction: 0.92);
  int _offerIndex = 0;

  List<Category>? _categories;
  List<MenuItem>? _items;
  List<Offer> _offerList = <Offer>[];
  List<Order> _orders = <Order>[];
  RestaurantSettings _settings = const RestaurantSettings();
  Object? _error;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final Repository repo = AppScope.repoOf(context);
    void guard(Object e) {
      if (mounted) setState(() => _error = e);
    }

    _subs.add(repo.categories().listen(
      (List<Category> v) => setState(() => _categories = v),
      onError: guard,
    ));
    _subs.add(repo.menuItems().listen(
      (List<MenuItem> v) => setState(() => _items = v),
      onError: guard,
    ));
    _subs.add(repo.offers().listen(
      (List<Offer> v) => setState(() => _offerList = v),
      onError: (Object _) {},
    ));
    _subs.add(repo.settings().listen(
      (RestaurantSettings v) => setState(() => _settings = v),
      onError: (Object _) {},
    ));
    _subs.add(repo.orders().listen(
      (List<Order> v) => setState(() => _orders = v),
      onError: (Object _) {},
    ));
  }

  @override
  void dispose() {
    for (final StreamSubscription<dynamic> sub in _subs) {
      sub.cancel();
    }
    _offers.dispose();
    super.dispose();
  }

  Order? get _activeOrder {
    for (final Order order in _orders) {
      if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled) {
        return order;
      }
    }
    return null;
  }

  List<MenuItem> get _popular =>
      (_items ?? <MenuItem>[]).where((MenuItem i) => i.isPopular).take(8).toList();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final bool loading = _items == null && _error == null;
    final String name = state.profile?.displayName ?? '';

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
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x3, Space.x5, 0),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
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
                          style: text.titleLarge,
                        ),
                        Text(
                          AppConfig.brandLatin,
                          style: text.labelSmall?.copyWith(letterSpacing: 2, fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_activeOrder != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, 0),
                child: ActiveOrderStrip(order: _activeOrder!),
              ),
            if (_error != null)
              ErrorState(
                title: context.t('error_title'),
                body: context.t('error_body'),
                retryLabel: context.t('retry'),
                onRetry: () {
                  for (final StreamSubscription<dynamic> sub in _subs) {
                    sub.cancel();
                  }
                  _subs.clear();
                  setState(() {
                    _error = null;
                    _items = null;
                    _categories = null;
                  });
                  _subscribe();
                },
              )
            else ...<Widget>[
              if (_offerList.isNotEmpty) ...<Widget>[
                SectionHeader(
                  title: context.t('offers'),
                  trailing: TextButton(
                    onPressed: () => state.openMenu(),
                    child: Text(
                      context.t('see_all'),
                      style: const TextStyle(color: AppColors.gold, fontSize: 12),
                    ),
                  ),
                ),
                SizedBox(
                  height: 168,
                  child: PageView.builder(
                    controller: _offers,
                    itemCount: _offerList.length,
                    onPageChanged: (int i) => setState(() => _offerIndex = i),
                    itemBuilder: (BuildContext context, int i) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.x1),
                      child: OfferCard(offer: _offerList[i], onTap: () => state.openMenu()),
                    ),
                  ),
                ),
                if (_offerList.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List<Widget>.generate(_offerList.length, (int i) {
                        final bool on = i == _offerIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: on ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: on ? AppColors.gold : AppColors.stroke,
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
              SectionHeader(title: context.t('restaurant_card')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.x5),
                child: _restaurantCard(context),
              ),
              SectionHeader(
                title: context.t('quick_categories'),
                trailing: TextButton(
                  onPressed: () => state.openMenu(),
                  child: Text(
                    context.t('see_all'),
                    style: const TextStyle(color: AppColors.gold, fontSize: 12),
                  ),
                ),
              ),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: Space.x5),
                  child: _CategorySkeletonRow(),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.x5),
                  child: _categoryGrid(context, _categories ?? <Category>[]),
                ),
              SectionHeader(title: context.t('popular')),
              if (loading)
                const SizedBox(
                  height: 98,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: Space.x5),
                    child: Skeleton(height: 88, radius: Radii.md),
                  ),
                )
              else
                SizedBox(
                  height: 98,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Space.x5),
                    children: _popular
                        .map((MenuItem item) => PopularDishCard(
                              item: item,
                              onTap: () => showItemSheet(context, item),
                            ))
                        .toList(),
                  ),
                ),
              const SizedBox(height: Space.x8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _restaurantCard(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Space.x4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: AppColors.strokeSoft),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Pill(
                label: _settings.isOpen ? context.t('open_now') : context.t('closed_now'),
                icon: Icons.circle,
                color: _settings.isOpen ? AppColors.success : AppColors.danger,
              ),
              const SizedBox(width: Space.x2),
              Pill(
                label: '${context.t('delivery_time')} · ${_settings.deliveryMinutes} ${context.t('minutes')}',
                icon: Icons.delivery_dining_rounded,
                color: AppColors.gold,
              ),
            ],
          ),
          const SizedBox(height: Space.x4),
          Row(
            children: <Widget>[
              Expanded(
                child: _fact(context, Icons.schedule_rounded, context.t('open_hours_short'),
                    _settings.hours(context.isArabic)),
              ),
              Expanded(
                child: _fact(context, Icons.shopping_bag_outlined, context.t('min_order_short'),
                    Fmt.price(_settings.minOrder, context.t('currency'))),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.place_outlined, size: 16, color: AppColors.textFaint),
              const SizedBox(width: Space.x2),
              Expanded(
                child: Text(_settings.address(context.isArabic), style: text.bodySmall),
              ),
            ],
          ),
          if (_settings.phone.isNotEmpty) ...<Widget>[
            const SizedBox(height: Space.x3),
            Row(
              children: <Widget>[
                const Icon(Icons.call_outlined, size: 16, color: AppColors.textFaint),
                const SizedBox(width: Space.x2),
                Text(
                  _settings.phone,
                  textDirection: TextDirection.ltr,
                  style: text.bodySmall?.copyWith(color: AppColors.text),
                ),
                const Spacer(),
                Pill(label: context.t('call'), icon: Icons.phone_in_talk_outlined, color: AppColors.gold),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _fact(BuildContext context, IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icon, size: 14, color: AppColors.textFaint),
            const SizedBox(width: 5),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.text,
                fontSize: 12.5,
                height: 1.35,
              ),
        ),
      ],
    );
  }

  Widget _categoryGrid(BuildContext context, List<Category> categories) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: Space.x3,
        crossAxisSpacing: Space.x3,
        childAspectRatio: 1.5,
      ),
      itemCount: categories.length,
      itemBuilder: (BuildContext context, int index) {
        final Category category = categories[index];
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(Radii.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.md),
            onTap: () => AppScope.of(context).openMenu(category: category.id),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: AppColors.strokeSoft),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(_categoryIcon(category.slug), size: 20, color: AppColors.gold),
                  const SizedBox(height: Space.x2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      category.name(context.isArabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.text,
                            fontSize: 11.5,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _categoryIcon(String slug) => switch (slug) {
        'grill' => Icons.local_fire_department_rounded,
        'mezze' => Icons.rice_bowl_rounded,
        'sandwiches' => Icons.lunch_dining_rounded,
        'mains' => Icons.dinner_dining_rounded,
        'desserts' => Icons.cake_rounded,
        'drinks' => Icons.local_cafe_rounded,
        _ => Icons.restaurant_menu_rounded,
      };
}

class _CategorySkeletonRow extends StatelessWidget {
  const _CategorySkeletonRow();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: Space.x3,
        crossAxisSpacing: Space.x3,
        childAspectRatio: 1.5,
      ),
      itemCount: 6,
      itemBuilder: (BuildContext context, int index) =>
          const Skeleton(height: double.infinity, radius: Radii.md),
    );
  }
}
