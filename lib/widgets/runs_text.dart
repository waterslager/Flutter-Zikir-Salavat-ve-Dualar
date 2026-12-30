import 'package:flutter/material.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';

/// Renkli metin. Vurgulu harflerin rengi Word'deki özgün koddan gelir; tema yalnızca
/// [ZikirPalette.emphasis] ile (koyu modda açarak) uyarlar. İki renk hiçbir zaman birleşmez.
/// Türkçe metinler (başlıklar dahil) okuyucu ayarına göre düz ya da italiktir; Arapçada italik yoktur.
/// Renkli harfler (Türkçe metinde) kalındır.
class RunsText extends StatelessWidget {
  const RunsText({
    super.key,
    required this.runs,
    required this.style,
    this.textAlign,
    this.maxLines,
    this.locale,
    this.strutStyle,
    this.arabic = false,
    this.uniform = false,
  });

  final List<RunSpan> runs;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;
  final Locale? locale;
  final StrutStyle? strutStyle;
  final bool arabic;

  /// true: bütün parçalar aynı renk ve kalınlıkta (gri kaynak/açıklama notları).
  final bool uniform;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final settings = ReaderScope.of(context);


    TextStyle styleFor(RunSpan r) {
      final fs = !arabic && settings.italic ? FontStyle.italic : FontStyle.normal;
      if (uniform) return TextStyle(fontStyle: fs);
      if (r.color != null) {
        final color = p.emphasis(r.color!);
        final span = TextStyle(color: color, fontStyle: fs);
        if (arabic) return span;
        return ZikirFonts.bold(span);
      }
      if (r.aside) return TextStyle(color: p.aside, fontStyle: fs);
      if (r.plain) return TextStyle(color: p.ink, fontStyle: fs);
      if (r.green) {
        final span = TextStyle(color: p.green, fontStyle: fs);
        return arabic ? span : ZikirFonts.bold(span);
      }
      return TextStyle(fontStyle: fs);
    }

    return Text.rich(
      TextSpan(
        style: style,
        children: [for (final r in runs) TextSpan(text: r.text, style: styleFor(r))],
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
      locale: locale,
      strutStyle: strutStyle,
    );
  }
}
