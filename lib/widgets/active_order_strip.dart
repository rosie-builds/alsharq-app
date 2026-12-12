import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../screens/order_detail_screen.dart';
import 'status.dart';

/// Compact "your order is on its way" strip, shared by the home and orders tabs.
class ActiveOrderStrip extends StatelessWidget {
  const ActiveOrderStrip({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double progress = (order.status.flowIndex / 4).clamp(0.05, 1.0);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(Radii.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(order: order)),
        ),
        child: Ink(
          padding: const EdgeInsets.all(Space.x4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: <Color>[
                AppColors.gold.withValues(alpha: 0.10),
                AppColors.surface,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.delivery_dining_rounded, size: 18, color: AppColors.gold),
                  const SizedBox(width: Space.x2),
                  Text(context.t('active_order'), style: text.titleMedium?.copyWith(fontSize: 14)),
                  const SizedBox(width: Space.x2),
                  Text(
                    Fmt.orderNumber(order.id),
                    style: text.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: Space.x3),
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: AppColors.stroke,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                ),
              ),
              const SizedBox(height: Space.x2),
              Row(
                children: <Widget>[
                  Text(
                    context.t('active_order_hint'),
                    style: text.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  Text(
                    context.t('track_live'),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.gold),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
