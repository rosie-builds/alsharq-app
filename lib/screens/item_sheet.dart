import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';
import '../widgets/app_image.dart';
import '../widgets/qty_stepper.dart';
import '../widgets/status.dart';

Future<void> showItemSheet(BuildContext context, MenuItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ItemSheet(item: item),
  );
}

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({required this.item});

  final MenuItem item;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final MenuItem item = widget.item;
    final TextTheme text = Theme.of(context).textTheme;
    final String currency = context.t('currency');

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Stack(
            children: <Widget>[
              AppImage(
                path: item.image,
                height: 230,
                width: double.infinity,
                radius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
              ),
              Positioned(
                top: Space.x3,
                right: Space.x3,
                child: Material(
                  color: AppColors.bg.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(Icons.close_rounded, size: 18, color: AppColors.text),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(item.name(context.isArabic), style: text.headlineMedium),
                  const SizedBox(height: Space.x2),
                  Wrap(
                    spacing: Space.x2,
                    runSpacing: Space.x2,
                    children: <Widget>[
                      if (item.isSpicy)
                        Pill(
                          label: context.t('spicy'),
                          icon: Icons.local_fire_department_rounded,
                          color: AppColors.danger,
                        ),
                      if (item.isVegetarian)
                        Pill(
                          label: context.t('vegetarian'),
                          icon: Icons.eco_rounded,
                          color: AppColors.success,
                        ),
                      if (item.calories != null)
                        Pill(
                          label: '${item.calories} ${context.t('kcal')}',
                          icon: Icons.bolt_rounded,
                          color: AppColors.textMuted,
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.x3),
                  Text(item.description(context.isArabic), style: text.bodyLarge?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.6,
                  )),
                  const SizedBox(height: Space.x5),
                  Row(
                    children: <Widget>[
                      Text(
                        Fmt.price(item.price, currency),
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.hasDiscount) ...<Widget>[
                        const SizedBox(width: Space.x2),
                        Text(
                          Fmt.price(item.compareAtPrice!, currency),
                          style: const TextStyle(
                            color: AppColors.textFaint,
                            fontSize: 13,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                      const Spacer(),
                      QtyStepper(
                        quantity: _quantity,
                        min: 1,
                        onChanged: (int value) => setState(() => _quantity = value < 1 ? 1 : value),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x4),
              child: AppButton(
                label: '${context.t('add_to_cart')} · ${Fmt.price(item.price * _quantity, currency)}',
                icon: Icons.shopping_bag_outlined,
                onPressed: !item.isAvailable
                    ? null
                    : () {
                        state.add(item, quantity: _quantity);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.t('item_added'))),
                        );
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
