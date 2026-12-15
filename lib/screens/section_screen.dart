import 'package:flutter/material.dart';

import '../models.dart';
import '../section_style.dart';
import '../theme.dart';
import '../widgets/color_legend.dart';
import '../widgets/dua_card.dart';
import '../widgets/settings_sheet.dart';
import '../settings.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.section, this.index = 0});

  final DuaSection section;
  final int index;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    final st = SectionStyle.of(section.id, index);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const Text(''),
            actions: [
              IconButton(
                tooltip: settings.dark ? 'Gündüz teması' : 'Gece teması',
                icon: Icon(settings.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                onPressed: () => settings.dark = !settings.dark,
              ),
              IconButton(
                tooltip: 'Okuma ayarları',
                icon: const Icon(Icons.text_fields_rounded),
                onPressed: () => showReaderSettings(context),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: Color(st.accent), shape: BoxShape.circle),
                    child: Icon(st.icon, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(section.title,
                            style: ZikirFonts.sans(21, weight: FontWeight.w800, color: p.title, height: 1.2)),
                        const SizedBox(height: 2),
                        Text('${section.cards.length} duâ',
                            style: ZikirFonts.sans(13, color: p.info, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: ColorLegend(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 40),
            sliver: SliverList.separated(
              itemCount: section.cards.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (_, i) => DuaCardView(card: section.cards[i], number: i + 1),
            ),
          ),
        ],
      ),
    );
  }
}
