import 'package:flutter/material.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/color_legend.dart';
import '../widgets/medallion.dart';
import '../widgets/settings_sheet.dart';
import 'section_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const Text('Zikir · İstiğfar · Duâ'),
            actions: [
              IconButton(
                tooltip: 'Okuma ayarları',
                icon: const Icon(Icons.text_fields_rounded),
                onPressed: () => showReaderSettings(context),
              ),
            ],
          ),
          SliverToBoxAdapter(child: _Header(library: library)),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: ColorLegend(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            sliver: SliverList.separated(
              itemCount: library.sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _SectionTile(index: i, section: library.sections[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: p.paperDeep,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldSoft, width: 1.5),
      ),
      child: Column(
        children: [
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                textAlign: TextAlign.center, style: ZikirFonts.arabic(28, color: ZikirPalette.of(context).ink)),
          ),
          const SizedBox(height: 2),
          Text(
            '${library.sections.length} bölüm · ${library.cardCount} duâ ve zikir',
            style: ZikirFonts.sans(13, color: p.info),
          ),
        ],
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.index, required this.section});

  final int index;
  final DuaSection section;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Material(
      color: p.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Medallion(label: '${index + 1}', size: 42),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.title,
                        style: ZikirFonts.serif(16.5,
                            weight: FontWeight.w700, color: p.title, height: 1.3)),
                    const SizedBox(height: 2),
                    Text('${section.cards.length} duâ',
                        style: ZikirFonts.sans(12.5, color: p.info)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.gold),
            ],
          ),
        ),
      ),
    );
  }
}
