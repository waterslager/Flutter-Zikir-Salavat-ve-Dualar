import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// Renkli metin. Vurgulu harflerin rengi Word'deki özgün koddan gelir; tema yalnızca
/// [ZikirPalette.emphasis] ile (koyu modda açarak) uyarlar. İki renk hiçbir zaman birleşmez.
class RunsText extends StatelessWidget {
  const RunsText(
      {super.key,
      required this.runs,
      required this.style,
      this.textAlign,
      this.maxLines,
      this.locale,
      this.strutStyle});

  final List<RunSpan> runs;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;
  final Locale? locale;
  final StrutStyle? strutStyle;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    TextStyle styleFor(RunSpan r) {
      // İtalik, Word'deki parçadan gelir; taban stil italik dayatmaz.
      final fs = r.italic ? FontStyle.italic : FontStyle.normal;
      if (r.color != null) {
        return TextStyle(color: p.emphasis(r.color!), fontStyle: fs);   // kalın YOK; yalnızca renk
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
      locale: locale,
      strutStyle: strutStyle,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
    );
  }
}
