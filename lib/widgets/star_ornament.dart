import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Sekiz köşeli yıldız (Rub el Hizb) süsü; kartlara yumuşak bir İslami desen katar.
class StarOrnament extends StatelessWidget {
  const StarOrnament({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(color));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final c = size.center(Offset.zero);
    final r = size.width / 2 * 0.92;
    for (final k in [0, 1]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = math.pi / 2 * i + k * math.pi / 4 + math.pi / 4;
        final pt = c + Offset(math.cos(a), math.sin(a)) * r;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(c, r * 0.62, paint);
    canvas.drawCircle(c, r * 0.3, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
