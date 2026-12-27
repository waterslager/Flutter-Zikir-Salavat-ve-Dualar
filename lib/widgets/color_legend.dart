import 'package:flutter/material.dart';

import '../settings.dart';
import '../theme.dart';

/// Renk rehberi: iki vurgu rengini ve hangi Arapça harfe karşılık geldiğini gösterir.
/// Kalın harfler = koyu kırmızı (Word FF0000), ince harfler = açık kırmızı/turuncu (Word C00000).
class ColorLegend extends StatelessWidget {
  const ColorLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Group(
            color: p.thick,
            samples: 'k  t  h  z  s',
            title: 'Kalın harfler',
            subtitle: 'Koyu kırmızı renk',
            rows: const [
              _Item('K - k', 'Kaf', 'ق'),
              _Item('T - t', 'Tı veya Ta', 'ط'),
              _Item('H - h', 'Hı', 'خ'),
              _Item('Z - z', 'Zâ', 'ظ', peltek: true),
              _Item('S - s', 'Sad', 'ص'),
            ],
          ),
          const SizedBox(height: 14),
          _Group(
            color: p.thin,
            samples: 'h  z  s',
            title: 'İnce harfler',
            subtitle: 'Turuncu renk',
            rows: const [
              _Item('H - h', 'Ha', 'ح'),
              _Item('Z - z', 'Zel', 'ذ', peltek: true),
              _Item('S - s', 'Se', 'ث', peltek: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _Item {
  const _Item(this.letters, this.name, this.arabic, {this.peltek = false});

  final String letters;
  final String name;
  final String arabic;
  final bool peltek;
}

class _Group extends StatelessWidget {
  const _Group({
    required this.color,
    required this.samples,
    required this.title,
    required this.subtitle,
    required this.rows,
  });

  final Color color;
  final String samples;
  final String title;
  final String subtitle;
  final List<_Item> rows;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final underline = color == p.thin && ReaderScope.of(context).underline;
    final muted = ZikirFonts.sans(13, color: p.info, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(samples,
                style: ZikirFonts.sans(19, color: color, weight: FontWeight.w700, height: 1.2)
                    .copyWith(decoration: underline ? TextDecoration.underline : null, decorationColor: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ZikirFonts.sans(14, color: p.title, weight: FontWeight.w600, height: 1.2)),
                  Text(subtitle, style: muted),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                      text: r.letters,
                      style: ZikirFonts.sans(14, color: color, weight: FontWeight.w700, height: 1.3)
                          .copyWith(decoration: underline ? TextDecoration.underline : null, decorationColor: color)),
                  TextSpan(text: ' / ${r.name} (', style: muted),
                  TextSpan(text: r.arabic, style: ZikirFonts.arabic(16, color: p.ink).copyWith(height: 1.3)),
                  TextSpan(text: ')${r.peltek ? ' Peltek' : ''}', style: muted),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
