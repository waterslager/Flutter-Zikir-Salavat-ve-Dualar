import 'package:flutter/material.dart';

import '../models.dart';
import '../section_style.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/color_legend.dart';
import '../widgets/daily_dua.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/star_ornament.dart';
import 'section_screen.dart';

const appTitle = 'Zikir Salavat ve Dualar';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    final pick = library.dailyPick(DateTime.now());
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const Text(appTitle),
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
          SliverToBoxAdapter(child: _Hero(library: library)),
          if (pick != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: DailyDuaCard(pick: pick),
              ),
            ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ColorLegend(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text('Bölümler',
                  style: ZikirFonts.sans(15, color: p.title, weight: FontWeight.w800)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                mainAxisExtent: 138,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) => _SectionTile(index: i, section: library.sections[i]),
                childCount: library.sections.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _greeting(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 11) return 'Hayırlı sabahlar';
  if (h >= 11 && h < 17) return 'Hayırlı günler';
  if (h >= 17 && h < 21) return 'Hayırlı akşamlar';
  return 'Hayırlı geceler';
}

class _Hero extends StatelessWidget {
  const _Hero({required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [p.heroA, p.heroB],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              bottom: -34,
              child: StarOrnament(size: 170, color: Color(0x22FFFFFF)),
            ),
            Positioned(
              left: -26,
              top: -26,
              child: StarOrnament(size: 96, color: Color(0x18FFFFFF)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_greeting(DateTime.now()),
                      style: ZikirFonts.sans(14, color: p.heroMuted, weight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        locale: const Locale('ar'),
                        textAlign: TextAlign.center,
                        style: ZikirFonts.arabic(30, color: p.heroText),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: Text(
                      '${library.sections.length} bölüm · ${library.cardCount} duâ ve zikir',
                      style: ZikirFonts.sans(13, color: p.heroMuted, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
    final st = SectionStyle.of(section.id, index);
    final accent = Color(st.accent);
    return Material(
      color: p.tint(st.accent, strength: p.dark ? 0.22 : 0.17),
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section, index: index)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                child: Icon(st.icon, color: Colors.white, size: 22),
              ),
              const Spacer(),
              Text(
                section.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: ZikirFonts.sans(15, weight: FontWeight.w800, color: p.title, height: 1.2),
              ),
              const SizedBox(height: 3),
              Text('${section.cards.length} duâ',
                  style: ZikirFonts.sans(12.5, color: p.info, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
