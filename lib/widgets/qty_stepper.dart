import 'package:flutter/material.dart';

import '../core/theme.dart';

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.compact = false,
    this.min = 0,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final bool compact;
  final int min;

  @override
  Widget build(BuildContext context) {
    final double size = compact ? 30 : 38;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: AppColors.stroke),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _button(
            icon: quantity <= min ? Icons.delete_outline_rounded : Icons.remove_rounded,
            size: size,
            onTap: () => onChanged(quantity - 1),
          ),
          SizedBox(
            width: compact ? 26 : 34,
            child: Center(
              child: Text(
                '$quantity',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 13 : 15,
                ),
              ),
            ),
          ),
          _button(
            icon: Icons.add_rounded,
            size: size,
            onTap: () => onChanged(quantity + 1),
            filled: true,
          ),
        ],
      ),
    );
  }

  Widget _button({
    required IconData icon,
    required double size,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Material(
      color: filled ? AppColors.gold : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: compact ? 16 : 18,
            color: filled ? AppColors.ink : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
