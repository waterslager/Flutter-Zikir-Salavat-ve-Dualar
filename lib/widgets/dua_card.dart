import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import 'runs_text.dart';

/// Tek bir duâ = tek kart. İsim, kaynak, fazilet/açıklama, Arapça, okunuş ve meal
/// aynı kartın içinde, aralarında az boşlukla, ara başlıksız sıralanır.
/// Kesik çizgi (divider) aynı duânın ilişkili parçalarını ayırır.
class DuaCardView extends StatelessWidget {
  const DuaCardView({super.key, required this.card});

  final DuaCard card;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: card.copyText));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Kopyalandı')));
  }

  @override
  Widget build(BuildContext context) {
    final s = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    final k = s.scale;
    final onlyArabic =
        !card.blocks.any((b) => b.type == BlockType.okunus || b.type == BlockType.meal) &&
            card.blocks.any((b) => b.type == BlockType.arabic);

    final children = <Widget>[];
    void add(Widget w, {double gap = 7}) {
      if (children.isNotEmpty) children.add(SizedBox(height: gap));
      children.add(w);
    }

    for (final b in card.blocks) {
      switch (b.type) {
        case BlockType.title:
          add(Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(b.plainText,
                    style: ZikirFonts.sans(19 * k, weight: FontWeight.w800, color: p.title, height: 1.25)),
              ),
              GestureDetector(
                onTap: () => _copy(context),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
                  child: Icon(Icons.copy_rounded, size: 19, color: p.gold),
                ),
              ),
            ],
          ), gap: 4);
        case BlockType.source:
          if (s.showInfo) {
            add(Text(b.plainText,
                style: ZikirFonts.sans(14 * k, color: p.info, style: FontStyle.italic, height: 1.3)),
                gap: 3);
          }
        case BlockType.info:
          if (s.showInfo) {
            add(Text(b.plainText, style: ZikirFonts.sans(15 * k, color: p.info, height: 1.35)));
          }
        case BlockType.arabic:
          final text = b.plainText;
          Widget ar = Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: double.infinity,
              child: Text(
                text,
                locale: const Locale('ar'),
                textAlign: text.length < 45 ? TextAlign.center : TextAlign.right,
                style: ZikirFonts.arabic(32 * k, color: p.ink),
              ),
            ),
          );
          if (onlyArabic) {
            ar = Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: p.arabicBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.goldSoft),
              ),
              child: ar,
            );
          }
          add(ar);
        case BlockType.okunus:
          add(RunsText(
            runs: b.runs,
            style: ZikirFonts.sans(20 * k, color: p.okunus, weight: FontWeight.w600, height: 1.35),
          ));
        case BlockType.meal:
          if (s.showMeal) {
            add(RunsText(
              runs: b.runs,
              style: ZikirFonts.sans(17.5 * k, color: p.meal, weight: FontWeight.w500, height: 1.4),
            ));
          }
        case BlockType.divider:
          add(_DashedLine(color: p.border), gap: 8);
      }
    }

    return GestureDetector(
      onLongPress: () => _copy(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
          boxShadow: p.dark
              ? null
              : const [BoxShadow(color: Color(0x12705010), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, width: double.infinity, child: CustomPaint(painter: _DashPainter(color)));
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
