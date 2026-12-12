import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Ambient light behind the content: three very soft halos that drift on a long
/// loop. Painted with radial-gradient shaders (no blur filters, no images), one
/// controller for the whole layer, wrapped in a RepaintBoundary so the rest of
/// the tree is never re-rasterised. Muted automatically when the route is not
/// on top (TickerMode) and frozen when the platform asks for reduced motion.
class NeonBackdrop extends StatefulWidget {
  const NeonBackdrop({super.key, required this.child, this.period = const Duration(seconds: 26)});

  final Widget child;
  final Duration period;

  @override
  State<NeonBackdrop> createState() => _NeonBackdropState();
}

class _NeonBackdropState extends State<NeonBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.3;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: ColoredBox(color: AppColors.bg)),
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) => CustomPaint(
                painter: _NeonPainter(t: _controller.value),
                isComplex: true,
                willChange: true,
              ),
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _NeonPainter extends CustomPainter {
  _NeonPainter({required this.t});

  /// 0 → 1 over one full loop.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final double a = t * 2 * math.pi;

    void halo(Offset center, double radius, Color color, double alpha) {
      final Rect rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[color.withValues(alpha: alpha), color.withValues(alpha: 0)],
            stops: const <double>[0, 1],
          ).createShader(rect),
      );
    }

    // Warm halo drifting across the top.
    halo(
      Offset(
        size.width * (0.72 + 0.12 * math.sin(a)),
        size.height * (0.10 + 0.05 * math.cos(a * 0.8)),
      ),
      size.width * 0.75,
      AppColors.gold,
      0.10,
    );

    // Ember glow low on the other side, half a cycle out of phase.
    halo(
      Offset(
        size.width * (0.18 + 0.10 * math.cos(a + math.pi * 0.7)),
        size.height * (0.72 + 0.06 * math.sin(a * 0.9 + 1.2)),
      ),
      size.width * 0.8,
      const Color(0xFFE2603A),
      0.07,
    );

    // A cold accent for depth, very faint.
    halo(
      Offset(
        size.width * (0.5 + 0.2 * math.sin(a * 0.6 + 2.1)),
        size.height * (0.42 + 0.1 * math.cos(a * 0.7)),
      ),
      size.width * 0.9,
      AppColors.info,
      0.035,
    );
  }

  @override
  bool shouldRepaint(covariant _NeonPainter oldDelegate) => oldDelegate.t != t;
}

/// Slow breathing glow used behind the selected tab icon.
class NeonPulse extends StatefulWidget {
  const NeonPulse({
    super.key,
    required this.child,
    required this.active,
    this.size = 34,
    this.period = const Duration(seconds: 3),
  });

  final Widget child;
  final bool active;
  final double size;
  final Duration period;

  @override
  State<NeonPulse> createState() => _NeonPulseState();
}

class _NeonPulseState extends State<NeonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = 0.5;
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (widget.active)
            AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) {
                final double glow = 0.35 + 0.25 * _controller.value;
                return Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        AppColors.gold.withValues(alpha: 0.22 * glow),
                        AppColors.gold.withValues(alpha: 0),
                      ],
                    ),
                  ),
                );
              },
            ),
          widget.child,
        ],
      ),
    );
  }
}
