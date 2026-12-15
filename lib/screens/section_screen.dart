import 'package:flutter/material.dart';

import '../models.dart';
import '../widgets/color_legend.dart';
import '../widgets/dua_card.dart';
import '../widgets/settings_sheet.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.section});

  final DuaSection section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(section.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Okuma ayarları',
                icon: const Icon(Icons.text_fields_rounded),
                onPressed: () => showReaderSettings(context),
              ),
            ],
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: ColorLegend(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 40),
            sliver: SliverList.separated(
              itemCount: section.cards.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, i) => DuaCardView(card: section.cards[i], number: i + 1),
            ),
          ),
        ],
      ),
    );
  }
}
