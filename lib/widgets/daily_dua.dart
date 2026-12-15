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
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: pick.section)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.wb_sunny_rounded, size: 18, color: p.gold),
                  const SizedBox(width: 8),
                  Text('Günün duâsı',
                      style: ZikirFonts.sans(13, color: p.gold, weight: FontWeight.w800)),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: p.gold),
                ],
              ),
              const SizedBox(height: 8),
              Text(pick.card.title ?? pick.section.title,
                  style: ZikirFonts.serif(15.5, weight: FontWeight.w700, color: p.title)),
              const SizedBox(height: 6),
              RunsText(
                runs: ok.runs,
                maxLines: 3,
                style: ZikirFonts.serif(15.5, color: p.okunus, height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
