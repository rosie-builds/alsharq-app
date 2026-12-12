import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Schematic delivery route: restaurant → customer, with the rider advancing
/// as the order status moves. Drawn in-app so it works offline and needs no
/// tile provider or API key.
class DeliveryRouteMap extends StatelessWidget {
  const DeliveryRouteMap({
    super.key,
    required this.progress,
    required this.restaurantLabel,
    required this.addressLabel,
    required this.riderLabel,
    required this.note,
    this.height = 190,
  });

  /// 0 (just placed) → 1 (delivered).
  final double progress;
  final String restaurantLabel;
  final String addressLabel;
  final String riderLabel;
  final String note;
  final double height;

  @override
  Widget build(BuildContext context) {
    final double t = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: CustomPaint(painter: _RoutePainter(progress: t)),
            ),
            Positioned(
              top: 10,
              right: 12,
              child: _pin(Icons.storefront_rounded, restaurantLabel, AppColors.gold),
            ),
            Positioned(
              bottom: 12,
              left: 12,
              child: _pin(Icons.home_rounded, addressLabel, AppColors.success),
            ),
            if (t > 0.02)
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.delivery_dining_rounded, size: 13, color: AppColors.text),
                      const SizedBox(width: 4),
                      Text(riderLabel, style: const TextStyle(fontSize: 10.5, color: AppColors.text)),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 10,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bg.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(
                  note,
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pin(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF101114));

    final Paint block = Paint()..color = const Color(0xFF17181C);
    final Paint street = Paint()
      ..color = const Color(0xFF202127)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    for (double y = size.height * 0.18; y < size.height; y += size.height * 0.34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), street);
    }
    for (double x = size.width * 0.16; x < size.width; x += size.width * 0.24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), street);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.26, size.height * 0.06, size.width * 0.2, size.height * 0.26),
        const Radius.circular(10),
      ),
      block,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.58, size.height * 0.58, size.width * 0.24, size.height * 0.3),
        const Radius.circular(10),
      ),
      block,
    );

    final Offset start = Offset(size.width * 0.86, size.height * 0.24);
    final Offset end = Offset(size.width * 0.16, size.height * 0.78);
    final Path route = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.62, size.height * 0.2,
        size.width * 0.5, size.height * 0.78,
        end.dx, end.dy,
      );

    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );

    final ui.PathMetric metric = route.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    final ui.Tangent? tangent = metric.getTangentForOffset(metric.length * progress);
    if (tangent != null) {
      final Offset p = tangent.position;
      canvas.drawCircle(p, 13, Paint()..color = AppColors.gold.withValues(alpha: 0.22));
      canvas.drawCircle(p, 8, Paint()..color = AppColors.gold);
      canvas.drawCircle(p, 3.2, Paint()..color = AppColors.ink);
    }

    canvas.drawCircle(start, 6, Paint()..color = AppColors.gold.withValues(alpha: 0.9));
    canvas.drawCircle(end, 6, Paint()..color = AppColors.success);
    canvas.drawCircle(
      end,
      11,
      Paint()
        ..color = AppColors.success.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: <Color>[Color(0x00000000), Color(0x66000000)],
          stops: <double>[0.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) => oldDelegate.progress != progress;
}

/// Maps an order status index (0-4) to a 0-1 route progress.
double progressForStatusIndex(int index) {
  const int last = 4;
  if (index <= 0) return 0;
  if (index >= last) return 1;
  return math.max(0.08, index / last);
}
