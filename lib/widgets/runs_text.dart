import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// Renkli metin. Vurgulu harflerin rengi Word'deki özgün koddan gelir; tema yalnızca
/// [ZikirPalette.emphasis] ile (koyu modda açarak) uyarlar. İki renk hiçbir zaman birleşmez.
class RunsText extends StatelessWidget {
  const RunsText(
      {super.key, required this.runs, required this.style, this.textAlign, this.maxLines});

  final List<RunSpan> runs;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    TextStyle? styleFor(RunSpan r) {
      if (r.color != null) {
        return TextStyle(color: p.emphasis(r.color!), fontWeight: FontWeight.w800);
      }
      if (r.aside) return TextStyle(color: p.aside, fontStyle: FontStyle.italic);
      return null;
    }

    return Text.rich(
      TextSpan(
        style: style,
        children: [for (final r in runs) TextSpan(text: r.text, style: styleFor(r))],
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
    );
  }
}
