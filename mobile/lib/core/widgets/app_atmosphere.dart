import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppAtmosphere extends StatelessWidget {
  final Widget child;

  const AppAtmosphere({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppTheme.background),
        Positioned(
          top: -180,
          right: -110,
          child: _Glow(
            size: 430,
            color: AppTheme.primary,
            opacity: 0.24,
          ),
        ),
        Positioned(
          bottom: -220,
          left: -170,
          child: _Glow(
            size: 520,
            color: AppTheme.tertiary,
            opacity: 0.17,
          ),
        ),
        Positioned(
          top: 280,
          left: -180,
          child: _Glow(
            size: 360,
            color: AppTheme.secondary,
            opacity: 0.09,
          ),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _AtmospherePatternPainter()),
        ),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _Glow({
    required this.size,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
          ),
        ),
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}

class _AtmospherePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.018)
      ..strokeWidth = 1;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
