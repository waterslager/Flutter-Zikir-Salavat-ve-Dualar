import 'package:flutter/material.dart';

import '../theme.dart';

/// Harf rehberi: okunuştaki iki AYRI vurgu rengini tanıtır (kalın: FF0000, ince: C00000).
class ColorLegend extends StatelessWidget {
  const ColorLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(child: _LegendItem(color: p.thick, sample: 'k  ğ  t', label: 'Kalın harf')),
          const SizedBox(width: 12),
          Expanded(child: _LegendItem(color: p.thin, sample: 'h  z  s', label: 'İnce harf')),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.sample, required this.label});

  final Color color;
  final String sample;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Row(
      children: [
        Text(sample,
            style: ZikirFonts.serif(18, color: color, weight: FontWeight.w800, height: 1.2)),
        const SizedBox(width: 10),
        Flexible(child: Text(label, style: ZikirFonts.sans(13, color: p.info))),
      ],
    );
  }
}
