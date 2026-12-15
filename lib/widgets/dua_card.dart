import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import 'medallion.dart';
import 'runs_text.dart';

/// Tek bir duâ kartı: başlık + kaynak, ardından Arapça / Okunuş / Meal bölümleri.
class DuaCardView extends StatelessWidget {
  const DuaCardView({super.key, required this.card, required this.number});

  final DuaCard card;
  final int number;

  @override
  Widget build(BuildContext context) {
    final s = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    final scale = s.scale;
    final body = <Widget>[];
    BlockType? last;

    for (final b in card.blocks) {
      Widget? w;
      switch (b.type) {
        case BlockType.title:
        case BlockType.source:
          break; // başlıkta gösterilir
        case BlockType.info:
          if (s.showInfo) w = _InfoNote(text: b.plainText, scale: scale);
        case BlockType.arabic:
          w = _ArabicPanel(text: b.plainText, scale: scale);
        case BlockType.okunus:
          w = _Panel(
            color: p.okunusBg,
            child: RunsText(
              runs: b.runs,
              style: ZikirFonts.serif(17.5 * scale, color: p.okunus, height: 1.7),
            ),
          );
        case BlockType.meal:
          if (s.showMeal) {
            w = _Panel(
              color: p.mealBg,
              child: RunsText(
                runs: b.runs,
                style: ZikirFonts.sans(15.5 * scale, color: p.meal, height: 1.6),
              ),
            );
          }
      }
      if (w == null) continue;
      final label = b.type != last ? _labelOf(b.type, p) : null;
      if (body.isNotEmpty) body.add(SizedBox(height: label != null ? 16 : 10));
      if (label != null) {
        body.add(label);
        body.add(const SizedBox(height: 8));
      }
      body.add(w);
      last = b.type;
    }

    final source = card.source;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border),
        boxShadow: p.dark
            ? null
            : const [BoxShadow(color: Color(0x14705010), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Medallion(label: '$number', size: 36),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.title ?? 'Duâ',
                      style: ZikirFonts.serif(16.5 * scale,
                          weight: FontWeight.w700, color: p.title, height: 1.3),
                    ),
                    if (source != null && s.showInfo) ...[
                      const SizedBox(height: 3),
                      Text(source,
                          style: ZikirFonts.sans(12 * scale,
                              color: p.info, style: FontStyle.italic, height: 1.35)),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kopyala',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.copy_rounded, size: 20, color: p.gold),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: card.copyText));
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Kopyalandı')));
                },
              ),
            ],
          ),
          if (body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14, right: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
            ),
        ],
      ),
    );
  }

  Widget? _labelOf(BlockType t, ZikirPalette p) {
    switch (t) {
      case BlockType.arabic:
        return _SectionLabel(text: 'ARAPÇA', color: p.gold);
      case BlockType.okunus:
        return _SectionLabel(text: 'OKUNUŞ', color: p.okunus);
      case BlockType.meal:
        return _SectionLabel(text: 'MEAL', color: p.meal);
      default:
        return null;
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(text,
            style: ZikirFonts.sans(11, color: color, weight: FontWeight.w800)
                .copyWith(letterSpacing: 1.4)),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }
}

class _ArabicPanel extends StatelessWidget {
  const _ArabicPanel({required this.text, required this.scale});

  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: p.arabicBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldSoft),
      ),
      // Arapça: sağdan sola yön, Arapça dil kodu (doğru şekillendirme için), harf aralığı yok.
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          text,
          locale: const Locale('ar'),
          textAlign: text.length < 60 ? TextAlign.center : TextAlign.right,
          style: ZikirFonts.arabic(28 * scale, color: p.ink),
        ),
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text, required this.scale});

  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.info_outline_rounded, size: 16, color: p.info),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: ZikirFonts.sans(13 * scale, color: p.info, style: FontStyle.italic, height: 1.5)),
        ),
      ],
    );
  }
}
