import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'app_image.dart';
import 'qty_stepper.dart';
import 'status.dart';

class MenuItemCard extends StatelessWidget {
  const MenuItemCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.currency,
    required this.onTap,
    required this.onAdd,
    required this.onQuantity,
  });

  final MenuItem item;
  final int quantity;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final ValueChanged<int> onQuantity;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(Radii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: AppColors.strokeSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    AppImage(
                      path: item.image,
                      radius: const BorderRadius.vertical(top: Radius.circular(Radii.lg)),
                    ),
                    Positioned(
                      top: Space.x2,
                      left: Space.x2,
                      right: Space.x2,
                      child: Row(
                        children: <Widget>[
                          if (item.isPopular)
                            Pill(
                              label: context.t('popular_badge'),
                              icon: Icons.local_fire_department_rounded,
                              color: AppColors.gold,
                              filled: true,
                            ),
                          const Spacer(),
                          if (item.hasDiscount)
                            Pill(
                              label: '-${Fmt.money(item.compareAtPrice! - item.price)}',
                              color: AppColors.danger,
                              filled: true,
                            ),
                        ],
                      ),
                    ),
                    if (!item.isAvailable)
                      Container(
                        color: AppColors.bg.withValues(alpha: 0.66),
                        alignment: Alignment.center,
                        child: Text(
                          context.t('unavailable'),
                          style: text.labelMedium?.copyWith(color: AppColors.text),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2 + 2, Space.x3, Space.x2 + 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.name(context.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.description(context.isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(fontSize: 11.5, height: 1.35),
                      ),
                      const Spacer(),
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              Fmt.price(item.price, currency),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.x2),
                          if (quantity > 0)
                            QtyStepper(
                              quantity: quantity,
                              compact: true,
                              onChanged: onQuantity,
                            )
                          else
                            _AddButton(onTap: item.isAvailable ? onAdd : null),
                        ],
                      ),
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

class _AddButton extends StatelessWidget {
  const _AddButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null ? AppColors.surfaceHigh : AppColors.gold,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            Icons.add_rounded,
            size: 18,
            color: onTap == null ? AppColors.textFaint : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
