import 'package:flutter/material.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/daily_dua.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/star_ornament.dart';
import 'section_screen.dart';

const appTitle = 'Zikir Salavat ve Dualar';

/// Ana sayfa: kaydırma YOK. Bölüm kutuları ekran yüksekliğine göre kendiliğinden boyutlanır;
/// ilk bölüm (Namazdan Sonra Duâ) öne çıkan geniş kutudur, son kutu da tam genişliktedir.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  /// Kutu yerleşimi: dikeyde 1 + 2'li satırlar (+ tek kalan tam genişlik), yatayda 4 sütun.
  static List<List<int>> _rows(int n, bool landscape) {
    final rows = <List<int>>[];
    if (landscape) {
      for (var i = 0; i < n; i += 4) {
        rows.add([for (var j = i; j < i + 4 && j < n; j++) j]);
      }
      return rows;
    }
    if (n > 0) rows.add([0]);
    for (var i = 1; i < n; i += 2) {
      rows.add([i, if (i + 1 < n) i + 1]);
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    final pick = library.dailyPick(DateTime.now());
    const gap = 8.0;
    return Scaffold(
      appBar: AppBar(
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
      // Yan çevirmede çentik ve alt gezinme çubuğu alanına taşmamak için güvenli alan.
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: LayoutBuilder(
            builder: (context, box) {
              final landscape = box.maxWidth > box.maxHeight;
              final rows = _rows(library.sections.length, landscape);
              final showDaily = pick != null && !landscape && box.maxHeight > 600;
              return Column(
                children: [
                  if (showDaily) ...[
                    DailyDuaCard(pick: pick),
                    const SizedBox(height: gap + 2),
                  ],
                  Expanded(
                    child: Column(
                      children: [
                        for (final (i, row) in rows.indexed) ...[
                          if (i > 0) const SizedBox(height: gap),
                          Expanded(
                            child: Row(
                              children: [
                                for (final (j, idx) in row.indexed) ...[
                                  if (j > 0) const SizedBox(width: gap),
                                  Expanded(
                                    child: _SectionTile(
                                      section: library.sections[idx],
                                      hero: idx == 0,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section, required this.hero});

  final DuaSection section;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final fg = hero ? p.heroText : p.title;
    final radius = BorderRadius.circular(18);
    return Material(
      color: hero ? Colors.transparent : p.tint(0xFF7DB356, strength: p.dark ? 0.22 : 0.17),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: hero
            ? BoxDecoration(
                gradient: LinearGradient(
                  colors: [p.heroA, p.heroB],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              )
            : null,
        child: InkWell(
          onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
          child: Stack(
            children: [
              Positioned(
                right: -16,
                bottom: -16,
                child: StarOrnament(
                  size: 72,
                  color: hero ? const Color(0x26FFFFFF) : p.gold.withAlpha(46),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: LayoutBuilder(
                  builder: (context, c) => Align(
                    alignment: Alignment.centerLeft,
                    // Uzun adlar alt satıra kayar; yine sığmazsa kutuya sığacak kadar küçülür.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: c.maxWidth,
                        child: Text(
                          section.title,
                          style: ZikirFonts.sans(
                            hero ? 16 : 13.5,
                            weight: hero ? FontWeight.w600 : FontWeight.w400,
                            color: fg,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
