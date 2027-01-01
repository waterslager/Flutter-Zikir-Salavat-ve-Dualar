import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import 'runs_text.dart';

/// Tek bir duâ = tek kart. İsim, Arapça, okunuş, meal, kaynak/açıklama aynı kartta sıralanır.
/// Aynı türden ardışık paragraflar (okunuş-okunuş, meal-meal) arasında boşluk yoktur;
/// kesik çizgi (divider) aynı duânın ilişkili parçalarını ayırır.
class DuaCardView extends StatelessWidget {
  const DuaCardView({super.key, required this.card, required this.number});

  final DuaCard card;

  /// Bölüm içindeki sıra numarası (geçici; düzeltme gereken duâyı bulmak için).
  final int number;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: card.copyText));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Kopyalandı')));
  }

  static double _gap(BlockType prev, BlockType cur) {
    const body = [BlockType.arabic, BlockType.okunus, BlockType.meal];
    if (prev == cur && body.contains(cur)) return 0; // aynı türden paragraflar bitişik
    if (prev == BlockType.divider || cur == BlockType.divider) return 8;
    if (prev == BlockType.title) return 4;
    if ((prev == BlockType.source || prev == BlockType.info) &&
        (cur == BlockType.source || cur == BlockType.info)) {
      return 2;
    }
    return 6;
  }

  @override
  Widget build(BuildContext context) {
    final s = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    final k = s.scale;

    final children = <Widget>[];
    BlockType? last;
    void add(BlockType t, Widget w) {
      if (last != null) children.add(SizedBox(height: _gap(last!, t)));
      children.add(w);
      last = t;
    }

    children.add(Text('$number', style: ZikirFonts.sans(9, color: p.info, height: 1.2)));

    for (final b in card.blocks) {
      switch (b.type) {
        case BlockType.title:
          add(
            b.type,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: RunsText(
                    runs: b.runs,
                    style: ZikirFonts.sans(10 * k, weight: FontWeight.w500, color: p.thick, height: 1.25),
                  ),
                ),
                if (identical(b, card.blocks.first))
                GestureDetector(
                  onTap: () => _copy(context),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 0, 2),
                    child: Icon(Icons.copy_rounded, size: 17, color: p.gold),
                  ),
                ),
              ],
            ),
          );
        case BlockType.source:
        case BlockType.info:
          if (s.showInfo) {
            add(
              b.type,
              RunsText(
                  runs: b.runs, uniform: true, style: ZikirFonts.sans(11.5 * k, color: p.info, height: 1.25)),
            );
          }
        case BlockType.arabic:
          // Harekeli Arapçada satır aralığı yazı boyutunun ~2 katıdır (mushaf/kitap standardı);
          // strut tüm satırları eşit yükseklikte tutar, harekeler alt/üst satıra değmez.
          final arStyle = ZikirFonts.arabic(19 * k, color: p.ink);
          add(
            b.type,
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: p.arabicBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.goldSoft),
              ),
              // Arapça: sağdan sola ve sağa yaslı (ortalı değil); iki tonlu parçalar RunsText ile renklenir.
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: SizedBox(
                  width: double.infinity,
                  child: RunsText(
                    runs: b.runs,
                    arabic: true,
                    locale: const Locale('ar'),
                    textAlign: TextAlign.right,
                    style: arStyle,
                    strutStyle: StrutStyle.fromTextStyle(arStyle, forceStrutHeight: true),
                  ),
                ),
              ),
            ),
          );
        case BlockType.okunus:
          if (s.showOkunus) {
            add(
              b.type,
              RunsText(
                runs: b.runs,
                style: ZikirFonts.sans(14.4 * k,
                    color: p.okunus, weight: FontWeight.w400, height: 1.25),
              ),
            );
          }
        case BlockType.meal:
          if (s.showMeal) {
            add(
              b.type,
              RunsText(
                runs: b.runs,
                style: ZikirFonts.sans(14.4 * k, color: p.meal, weight: FontWeight.w400, height: 1.25),
              ),
            );
          }
        case BlockType.divider:
          add(b.type, _DashedLine(color: p.border));
      }
    }

    return GestureDetector(
      onLongPress: () => _copy(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
        decoration: BoxDecoration(
          color: p.duaCard,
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
