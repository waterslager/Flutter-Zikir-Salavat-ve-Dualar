import 'package:flutter/material.dart';

import '../theme.dart';

/// Mushaftaki ayet sonu madalyonundan esinlenen numara rozeti.
class Medallion extends StatelessWidget {
  const Medallion({super.key, required this.label, this.size = 38});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.goldSoft,
        border: Border.all(color: p.gold, width: 1.5),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: p.medalInner),
        child: Center(
          child: Text(
            label,
            style: ZikirFonts.sans(size * 0.34, color: p.ink, weight: FontWeight.w700, height: 1.0),
          ),
        ),
      ),
    );
  }
}
