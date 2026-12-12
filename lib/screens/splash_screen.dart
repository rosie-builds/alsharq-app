import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../state/app_scope.dart';
import 'auth_screen.dart';
import 'home_shell.dart';

/// Branded splash: the logo settles in on a breathing gold halo, a ring sweeps
/// around it, the name rises with a light sweep, then the app opens. One 2.2s
/// controller drives every stage; nothing blocks the first frame.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();

  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
  );
  late final Animation<double> _logoScale = Tween<double>(begin: 0.88, end: 1).animate(
    CurvedAnimation(parent: _intro, curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic)),
  );
  late final Animation<double> _ring = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.12, 0.62, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _nameIn = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.30, 0.70, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _latinIn = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.85, curve: Curves.easeOut),
  );
  late final Animation<double> _sweep = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.40, 0.95, curve: Curves.easeInOut),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.05, 0.95, curve: Curves.easeInOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _breath.value = 0.5;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2250), _next);
  }

  void _next() {
    if (!mounted) return;
    final bool signedIn = AppScope.of(context).signedIn;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => signedIn ? const HomeShell() : const AuthScreen(),
        transitionsBuilder: (_, Animation<double> anim, __, Widget child) =>
            FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Ambient light: two very soft halos, one breathing.
          AnimatedBuilder(
            animation: _breath,
            builder: (BuildContext context, Widget? _) => CustomPaint(
              painter: _SplashGlow(breath: _breath.value),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                const Spacer(flex: 5),
                SizedBox(
                  width: 168,
                  height: 168,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _ring,
                        builder: (BuildContext context, Widget? _) => CustomPaint(
                          size: const Size(168, 168),
                          painter: _RingPainter(progress: _ring.value),
                        ),
                      ),
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Container(
                            width: 118,
                            height: 118,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.6),
                                width: 1.2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.18),
                                  blurRadius: 40,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset('assets/brand/logo.png', fit: BoxFit.cover),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.x6),
                FadeTransition(
                  opacity: _nameIn,
                  child: AnimatedBuilder(
                    animation: _nameIn,
                    builder: (BuildContext context, Widget? child) => Transform.translate(
                      offset: Offset(0, 14 * (1 - _nameIn.value)),
                      child: child,
                    ),
                    child: Text(
                      AppConfig.brandNameAr,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(letterSpacing: 0.6),
                    ),
                  ),
                ),
                const SizedBox(height: Space.x2),
                FadeTransition(
                  opacity: _latinIn,
                  child: AnimatedBuilder(
                    animation: _latinIn,
                    builder: (BuildContext context, Widget? _) => Text(
                      AppConfig.brandLatin,
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 6 - 2.6 * _latinIn.value,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.x5),
                // Light sweep under the name.
                SizedBox(
                  width: 150,
                  height: 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: AnimatedBuilder(
                      animation: _sweep,
                      builder: (BuildContext context, Widget? _) => CustomPaint(
                        painter: _SweepPainter(progress: _sweep.value),
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                SizedBox(
                  width: 96,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: AnimatedBuilder(
                      animation: _progress,
                      builder: (BuildContext context, Widget? _) => LinearProgressIndicator(
                        value: _progress.value == 0 ? null : _progress.value,
                        minHeight: 3,
                        backgroundColor: AppColors.strokeSoft,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.x8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashGlow extends CustomPainter {
  _SplashGlow({required this.breath});

  final double breath;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.38);

    void halo(double radius, Color color, double alpha) {
      final Rect rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[color.withValues(alpha: alpha), color.withValues(alpha: 0)],
          ).createShader(rect),
      );
    }

    halo(size.width * 0.95, AppColors.gold, 0.05 + 0.03 * breath);
    halo(
      size.width * 0.55,
      const Color(0xFFE2603A),
      0.045 + 0.02 * (1 - breath),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashGlow oldDelegate) => oldDelegate.breath != breath;
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final Offset center = size.center(Offset.zero);
    final double radius = size.width / 2 - 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final double sweep = 2 * math.pi * progress;

    final Paint glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = AppColors.gold.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: sweep,
        colors: <Color>[
          AppColors.gold.withValues(alpha: 0.1),
          AppColors.gold,
          AppColors.goldSoft,
        ],
      ).createShader(rect);

    canvas.drawArc(rect, -math.pi / 2, sweep, false, glow);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, line);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.progress != progress;
}

class _SweepPainter extends CustomPainter {
  _SweepPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.strokeSoft);
    final double x = -0.4 + 1.8 * progress;
    final Rect band = Rect.fromLTWH(size.width * x, 0, size.width * 0.45, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[Color(0x00E9B44C), Color(0xFFF3D398), Color(0x00E9B44C)],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(covariant _SweepPainter oldDelegate) => oldDelegate.progress != progress;
}
