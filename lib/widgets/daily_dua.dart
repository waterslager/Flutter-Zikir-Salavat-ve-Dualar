import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/section_screen.dart';
import '../settings.dart';
import '../theme.dart';
import 'runs_text.dart';

/// "Günün duâsı": her gün sabit bir duâyı ana ekranda öne çıkarır.
class DailyDuaCard extends StatelessWidget {
  const DailyDuaCard({super.key, required this.pick});

  final DailyPick pick;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final ok = pick.card.blocks.firstWhere((b) => b.type == BlockType.okunus);
    return Material(
      color: p.dailyBg,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: pick.section)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.wb_sunny_rounded, size: 17, color: p.gold),
                  const SizedBox(width: 7),
                  Text('Günün duâsı',
                      style: ZikirFonts.sans(13.5, color: p.gold, weight: FontWeight.w800)),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, size: 17, color: p.gold),
                ],
              ),
              const SizedBox(height: 4),
              Text(pick.card.title ?? pick.section.title,
                  style: ZikirFonts.sans(14, weight: FontWeight.w800, color: p.thick, height: 1.25)),
              const SizedBox(height: 3),
              RunsText(
                runs: ok.runs,
                maxLines: 3,
                style: ZikirFonts.sans(14,
                    color: p.okunus, weight: FontWeight.w500, style: FontStyle.italic, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
