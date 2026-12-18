import 'package:flutter/material.dart';

import '../models.dart';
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
      // Yan çevirmede çentik ve alt gezinme çubuğu alanına taşmamak için güvenli alan.
      body: SafeArea(
        top: false,
        child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(appTitle),
            ),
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
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, i) => _SectionTile(section: library.sections[i]),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// Tüm bölüm rozetleri aynı renkte (zeytin yeşili tonu), ince ve uzun.
class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section});

  final DuaSection section;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Material(
      color: p.tint(0xFF7DB356, strength: p.dark ? 0.22 : 0.17),
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 7, 10, 7),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    section.title,
                    style: ZikirFonts.sans(13.5, weight: FontWeight.w400, color: p.title, height: 1.2),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: p.info),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
