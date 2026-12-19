import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// شکل «حباب مایع» — دایره‌ای با گوشه‌های ارگانیک.
/// با [seed] مشخص، شکل برای هر آهنگ ثابت و تکرارپذیر است.
class BlobClipper extends CustomClipper<Path> {
  BlobClipper({this.points = 9, this.variance = 0.09, this.seed = 7});

  final int points;
  final double variance;
  final int seed;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final rand = _SeededRandom(seed);

    final radii = List<double>.generate(
      points,
      (_) => radius * (1 - variance + rand.nextDouble() * variance * 2),
    );

    final vertices = <Offset>[];
    for (var i = 0; i < points; i++) {
      final angle = i / points * math.pi * 2;
      vertices.add(
        center + Offset(math.cos(angle), math.sin(angle)) * radii[i],
      );
    }

    Offset mid(Offset a, Offset b) => (a + b) / 2.0;

    final path = Path();
    final firstMid = mid(vertices.last, vertices.first);
    path.moveTo(firstMid.dx, firstMid.dy);
    for (var i = 0; i < points; i++) {
      final next = vertices[(i + 1) % points];
      final m = mid(vertices[i], next);
      path.quadraticBezierTo(vertices[i].dx, vertices[i].dy, m.dx, m.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant BlobClipper oldClipper) =>
      oldClipper.seed != seed ||
      oldClipper.points != points ||
      oldClipper.variance != variance;
}

/// مولد اعداد شبه‌تصادفی قطعی (LCG لمر).
class _SeededRandom {
  _SeededRandom(int seed) {
    _state = seed % 2147483647;
    if (_state <= 0) _state += 2147483646;
  }

  late int _state;

  double nextDouble() {
    _state = _state * 16807 % 2147483647;
    return (_state - 1) / 2147483646;
  }
}

/// حباب گرادیانی نارنجی — کاور جایگزین وقتی آهنگ آرت‌ورک ندارد.
/// اندازه‌اش را از والد بگیرد (داخل SizedBox/Expanded قرار بگیرد).
class GradientBlob extends StatelessWidget {
  const GradientBlob({super.key, this.seed = 7, this.child});

  final int seed;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: BlobClipper(seed: seed),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.blobGradient),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}
