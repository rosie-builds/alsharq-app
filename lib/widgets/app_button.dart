import 'package:flutter/material.dart';

import '../core/theme.dart';

enum AppButtonVariant { primary, secondary, ghost }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expand = true,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !loading;
    final Widget content = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.ink),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18, color: _foreground),
                const SizedBox(width: Space.x2),
              ],
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: _foreground,
                ),
              ),
            ],
          );

    final Widget body = Container(
      height: height,
      width: expand ? double.infinity : null,
      padding: expand ? null : const EdgeInsets.symmetric(horizontal: Space.x5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: variant == AppButtonVariant.primary && enabled ? AppColors.goldGradient : null,
        color: switch (variant) {
          AppButtonVariant.primary => enabled ? null : AppColors.surfaceHigh,
          AppButtonVariant.secondary => AppColors.surfaceAlt,
          AppButtonVariant.ghost => Colors.transparent,
        },
        borderRadius: BorderRadius.circular(Radii.md),
        border: variant == AppButtonVariant.ghost
            ? Border.all(color: AppColors.stroke)
            : null,
      ),
      child: content,
    );

    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(Radii.md),
          child: body,
        ),
      ),
    );
  }

  Color get _foreground => switch (variant) {
        AppButtonVariant.primary => AppColors.ink,
        AppButtonVariant.secondary => AppColors.text,
        AppButtonVariant.ghost => AppColors.textMuted,
      };
}
