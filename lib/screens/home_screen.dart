import 'package:flutter/material.dart';

import '../models.dart';
import '../section_style.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/daily_dua.dart';
import '../widgets/settings_sheet.dart';
import 'section_screen.dart';

const appTitle = 'Zikir Salavat ve Dualar';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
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
          SliverToBoxAdapter(child: _Hero()),
          if (pick != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: DailyDuaCard(pick: pick),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
            sliver: SliverList.separated(
              itemCount: library.sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _SectionTile(index: i, section: library.sections[i]),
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
  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [p.heroA, p.heroB],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(_greeting(DateTime.now()),
                style: ZikirFonts.sans(14, color: p.heroMuted, weight: FontWeight.w700)),
          ),
          Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: double.infinity,
              child: Text(
                'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                locale: const Locale('ar'),
                textAlign: TextAlign.center,
                style: ZikirFonts.arabic(28, color: p.heroText),
              ),
            ),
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
    final accent = SectionStyle.of(section.id, index).accent;
    return Material(
      color: p.tint(accent, strength: p.dark ? 0.22 : 0.17),
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Row(
            children: [
              Container(width: 6, height: 50, color: Color(accent)),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    section.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZikirFonts.sans(16.5, weight: FontWeight.w800, color: p.title, height: 1.15),
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.info),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}
