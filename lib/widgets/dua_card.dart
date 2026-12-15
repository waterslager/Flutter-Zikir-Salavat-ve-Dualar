import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import 'medallion.dart';
import 'runs_text.dart';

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

    for (final b in card.blocks) {
      Widget? w;
      switch (b.type) {
        case BlockType.title:
          break; // başlık üst satırda gösterilir
        case BlockType.info:
          if (s.showInfo) {
            w = Text(b.plainText,
                style: ZikirFonts.sans(12.5 * scale,
                    color: p.info, style: FontStyle.italic, height: 1.5));
          }
        case BlockType.arabic:
          w = Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: p.paperDeep,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.goldSoft),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(b.plainText,
                  textAlign: TextAlign.center, style: ZikirFonts.arabic(26 * scale, color: p.ink)),
            ),
          );
        case BlockType.okunus:
          w = Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: p.gold, width: 3)),
            ),
            child: RunsText(
              runs: b.runs,
              style: ZikirFonts.serif(17.5 * scale, color: p.okunus, height: 1.65),
            ),
          );
        case BlockType.meal:
          if (s.showMeal) {
            w = RunsText(
              runs: b.runs,
              style: ZikirFonts.sans(15 * scale, color: p.meal, height: 1.6),
            );
          }
      }
      if (w != null) {
        if (body.isNotEmpty) body.add(const SizedBox(height: 12));
        body.add(w);
      }
    }

    final title = card.title;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Medallion(label: '$number', size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title ?? '',
                  style: ZikirFonts.serif(15.5 * scale,
                      weight: FontWeight.w700, color: p.title, height: 1.35),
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
              padding: const EdgeInsets.only(top: 10, right: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
            ),
        ],
      ),
    );
  }
}
