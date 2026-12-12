import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.x6),
          child: Column(
            children: <Widget>[
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success.withValues(alpha: 0.12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.check_rounded, color: AppColors.success, size: 44),
              ),
              const SizedBox(height: Space.x6),
              Text(
                context.t('order_placed_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: Space.x2),
              Text(
                context.t('order_placed_body'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
              ),
              const Spacer(),
              AppButton(
                label: context.t('track_order'),
                icon: Icons.local_shipping_outlined,
                onPressed: () {
                  AppScope.of(context).setTab(3);
                  Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
                },
              ),
              const SizedBox(height: Space.x3),
              AppButton(
                label: context.t('back_to_menu'),
                variant: AppButtonVariant.ghost,
                onPressed: () {
                  AppScope.of(context).openMenu();
                  Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
