import 'package:flutter/material.dart';

import '../core/theme.dart';

/// One image widget for every source the menu can hold:
/// bundled assets (demo / seeded data) and remote URLs (Supabase storage).
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.radius = BorderRadius.zero,
  });

  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(borderRadius: radius, child: _content());
  }

  Widget _content() {
    final String? src = path;
    if (src == null || src.trim().isEmpty) return _placeholder();
    if (src.startsWith('http')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        frameBuilder: (BuildContext context, Widget child, int? frame, bool sync) {
          if (sync || frame != null) return child;
          return _placeholder();
        },
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) => _placeholder(),
      );
    }
    return Image.asset(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.surfaceAlt,
        alignment: Alignment.center,
        child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.textFaint, size: 26),
      );
}
