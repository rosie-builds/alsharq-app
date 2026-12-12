import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../state/app_scope.dart';
import '../widgets/neon_backdrop.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

/// Five-tab shell: home, menu, cart, orders, account.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: NeonBackdrop(
        child: IndexedStack(
          index: state.tab,
          children: const <Widget>[
          HomeScreen(),
          MenuScreen(),
          CartScreen(embedded: true),
          OrdersScreen(),
          ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: const _NavBar(),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.strokeSoft)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              _item(context, state, 0, Icons.home_rounded, Icons.home_outlined, 'tab_home'),
              _item(context, state, 1, Icons.restaurant_menu_rounded,
                  Icons.restaurant_menu_rounded, 'tab_menu'),
              _item(context, state, 2, Icons.shopping_bag_rounded,
                  Icons.shopping_bag_outlined, 'tab_cart',
                  badge: state.cartCount),
              _item(context, state, 3, Icons.receipt_long_rounded,
                  Icons.receipt_long_outlined, 'tab_orders'),
              _item(context, state, 4, Icons.person_rounded, Icons.person_outline_rounded,
                  'tab_profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    dynamic state,
    int index,
    IconData active,
    IconData idle,
    String labelKey, {
    int badge = 0,
  }) {
    final bool selected = state.tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => state.setTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                NeonPulse(
                  active: selected,
                  child: Icon(
                    selected ? active : idle,
                    size: 21,
                    color: selected ? AppColors.gold : AppColors.textFaint,
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    top: -5,
                    right: -7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      constraints: const BoxConstraints(minWidth: 15),
                      height: 15,
                      decoration: const BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.all(Radius.circular(Radii.pill)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              context.t(labelKey),
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.gold : AppColors.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Leaves any pushed route and lands on the menu tab.
void goToMenuTab(BuildContext context, {String category = 'all'}) {
  AppScope.of(context).openMenu(category: category);
  Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
}
