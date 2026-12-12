import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';

Color statusColor(OrderStatus status) => switch (status) {
      OrderStatus.pending => AppColors.warning,
      OrderStatus.confirmed => AppColors.info,
      OrderStatus.preparing => AppColors.goldSoft,
      OrderStatus.onTheWay => AppColors.info,
      OrderStatus.delivered => AppColors.success,
      OrderStatus.cancelled => AppColors.danger,
    };

IconData statusIcon(OrderStatus status) => switch (status) {
      OrderStatus.pending => Icons.receipt_long_rounded,
      OrderStatus.confirmed => Icons.check_circle_outline_rounded,
      OrderStatus.preparing => Icons.local_fire_department_rounded,
      OrderStatus.onTheWay => Icons.delivery_dining_rounded,
      OrderStatus.delivered => Icons.task_alt_rounded,
      OrderStatus.cancelled => Icons.close_rounded,
    };

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x2 + 2, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(statusIcon(status), size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            context.t(status.labelKey),
            style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Vertical tracker used on the order details screen.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == OrderStatus.cancelled) {
      return Row(
        children: <Widget>[
          const Icon(Icons.close_rounded, color: AppColors.danger, size: 18),
          const SizedBox(width: Space.x2),
          Text(
            context.t('status_cancelled'),
            style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
          ),
        ],
      );
    }

    final int current = status.flowIndex;
    return Column(
      children: List<Widget>.generate(OrderStatus.flow.length, (int index) {
        final OrderStatus step = OrderStatus.flow[index];
        final bool done = index <= current;
        final bool active = index == current;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Column(
                children: <Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: done ? AppColors.gold : AppColors.surfaceAlt,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: done ? AppColors.gold : AppColors.stroke,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : statusIcon(step),
                      size: 14,
                      color: done ? AppColors.ink : AppColors.textFaint,
                    ),
                  ),
                  if (index != OrderStatus.flow.length - 1)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: index < current ? AppColors.gold : AppColors.strokeSoft,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.x5, top: 3),
                  child: Text(
                    context.t(step.labelKey),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? AppColors.text
                          : done
                              ? AppColors.textMuted
                              : AppColors.textFaint,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final Color tone = color ?? AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? tone : tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: tone.withValues(alpha: filled ? 0.9 : 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 11, color: filled ? AppColors.ink : tone),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: filled ? AppColors.ink : tone,
            ),
          ),
        ],
      ),
    );
  }
}
