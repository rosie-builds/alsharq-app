import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';
import '../widgets/app_image.dart';
import '../widgets/empty_state.dart';
import '../widgets/qty_stepper.dart';
import 'checkout_screen.dart';
import 'home_shell.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, this.embedded = false});

  /// When true the cart is a tab (no back button, no nested scaffold bar).
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final String currency = context.t('currency');

    final Widget clearAction = state.cartIsEmpty
        ? const SizedBox.shrink()
        : TextButton(
            onPressed: () => _confirmClear(context),
            child: Text(
              context.t('remove'),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
          );

    final Widget body = state.cartIsEmpty
          ? EmptyState(
              icon: Icons.shopping_basket_outlined,
              title: context.t('empty_cart_title'),
              body: context.t('empty_cart_body'),
              action: AppButton(
                label: context.t('browse_menu'),
                expand: false,
                variant: AppButtonVariant.secondary,
                onPressed: () => goToMenuTab(context),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x8),
              children: <Widget>[
                ...state.cart.map((CartLine line) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.x3),
                      child: Container(
                        padding: const EdgeInsets.all(Space.x2 + 2),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(Radii.md),
                          border: Border.all(color: AppColors.strokeSoft),
                        ),
                        child: Row(
                          children: <Widget>[
                            AppImage(
                              path: line.image,
                              width: 62,
                              height: 62,
                              radius: BorderRadius.circular(Radii.sm),
                            ),
                            const SizedBox(width: Space.x3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    line.name(context.isArabic),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleMedium?.copyWith(fontSize: 14),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    Fmt.price(line.unitPrice, currency),
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            QtyStepper(
                              quantity: line.quantity,
                              compact: true,
                              onChanged: (int value) => state.setQuantity(line.itemId, value),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: Space.x2),
                _summaryCard(context, state.subtotal, state.cartCount),
              ],
            );

    final Widget? cta = state.cartIsEmpty
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x4),
              child: AppButton(
                label: context.t('checkout'),
                icon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
                ),
              ),
            ),
          );

    if (embedded) {
      return Column(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x3, Space.x5, 0),
              child: Row(
                children: <Widget>[
                  Text(context.t('cart'), style: Theme.of(context).textTheme.displayMedium),
                  const Spacer(),
                  clearAction,
                ],
              ),
            ),
          ),
          Expanded(child: body),
          if (cta != null) cta,
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('cart')), actions: <Widget>[clearAction]),
      body: body,
      bottomNavigationBar: cta,
    );
  }

  Widget _summaryCard(BuildContext context, double subtotal, int count) {
    final state = AppScope.of(context);
    final RestaurantSettings settings = state.settings;
    final String currency = context.t('currency');
    final double fee = settings.deliveryFee;
    final bool belowMin = subtotal < settings.minOrder;

    return Container(
      padding: const EdgeInsets.all(Space.x4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.strokeSoft),
      ),
      child: Column(
        children: <Widget>[
          _row(context, context.t('subtotal'), Fmt.price(subtotal, currency)),
          const SizedBox(height: Space.x2),
          _row(context, context.t('delivery_fee'), Fmt.price(fee, currency)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.x3),
            child: Divider(),
          ),
          Row(
            children: <Widget>[
              Text(
                context.t('total'),
                style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                Fmt.price(subtotal + fee, currency),
                style: const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          if (belowMin) ...<Widget>[
            const SizedBox(height: Space.x3),
            Container(
              padding: const EdgeInsets.all(Space.x3),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.info_outline_rounded, size: 15, color: AppColors.warning),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Text(
                      '${context.t('min_order_note')}: ${Fmt.price(settings.minOrder, currency)}',
                      style: const TextStyle(color: AppColors.warning, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Row(
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const Spacer(),
        Text(value, style: const TextStyle(color: AppColors.text, fontSize: 13.5)),
      ],
    );
  }

  void _confirmClear(BuildContext context) {
    final state = AppScope.of(context);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(context.t('empty_cart_title')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.t('cancel'), style: const TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              state.clearCart();
              Navigator.of(dialogContext).pop();
            },
            child: Text(context.t('ok'), style: const TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}
