import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'app_image.dart';

/// Compact horizontal dish card, shared by the home and menu tabs.
class PopularDishCard extends StatelessWidget {
  const PopularDishCard({super.key, required this.item, required this.onTap, this.width = 224});

  final MenuItem item;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        margin: const EdgeInsetsDirectional.only(end: Space.x3),
        padding: const EdgeInsets.all(Space.x2 + 2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: AppColors.strokeSoft),
        ),
        child: Row(
          children: <Widget>[
            AppImage(
              path: item.image,
              width: 74,
              height: 74,
              radius: BorderRadius.circular(Radii.sm),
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
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
