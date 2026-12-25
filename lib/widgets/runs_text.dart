import 'package:flutter/material.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';

/// Renkli metin. Vurgulu harflerin rengi Word'deki özgün koddan gelir; tema yalnızca
/// [ZikirPalette.emphasis] ile (koyu modda açarak) uyarlar. İki renk hiçbir zaman birleşmez.
/// Türkçe metinler okuyucu ayarına göre düz ya da italiktir (Word'deki italik başlıkta korunur); Arapçada italik yoktur.
/// Kalın: yalnızca turuncu/kırmızı harfler, ayarlardan açıksa.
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
    this.wordItalics = false,
  });

  final List<RunSpan> runs;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;
  final Locale? locale;
  final StrutStyle? strutStyle;
  final bool arabic;

  /// true: italik ayarı yerine Word'deki italik bilgisi kullanılır (başlıklar için).
  final bool wordItalics;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final settings = ReaderScope.of(context);

    bool italicOf(RunSpan r) {
      if (arabic) return false;
      if (wordItalics) return r.italic; // başlık: Word'deki biçim
      return settings.italic;
    }

    TextStyle styleFor(RunSpan r) {
      final fs = italicOf(r) ? FontStyle.italic : FontStyle.normal;
      if (r.color != null) {
        final bold = settings.boldEmphasis && !arabic;
        return TextStyle(
          color: p.emphasis(r.color!),
          fontStyle: fs,
          fontWeight: bold ? FontWeight.w700 : null,
        );
      }
      if (r.aside) return TextStyle(color: p.aside, fontStyle: fs);
      if (r.plain) return TextStyle(color: p.ink, fontStyle: fs);
      if (r.green) return TextStyle(color: p.okunus, fontStyle: fs);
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
