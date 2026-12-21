import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brand_logo.dart';
import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/settings_sheet.dart';
import 'section_screen.dart';

const appTitle = 'Zikir Salavat ve Dualar';

/// Ana sayfa: kaydırma YOK. Üstte logo + ad, altında "bento" düzeninde bölüm kutuları.
/// Kutular ad uzunluğuna göre farklı genişlik/yükseklikte olur ve ekranı tam doldurur;
/// ilk bölüm (Namazdan Sonra Duâ) öne çıkan büyük kutudur. Yan çevirmede 4 sütunlu eşit ızgara.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    return Scaffold(
      // SafeArea: çentik ve gezinme çubuğu alanına taşmaz.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final landscape = box.maxWidth > box.maxHeight;
            return Padding(
              padding: EdgeInsets.fromLTRB(14, landscape ? 4 : 8, 14, 14),
              child: Column(
                children: [
                  _Header(settings: settings, compact: landscape),
                  SizedBox(height: landscape ? 6 : 12),
                  Expanded(
                    child: _Bento(
                      sections: library.sections,
                      landscape: landscape,
                      width: box.maxWidth - 28,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.settings, required this.compact});

  final ReaderSettings settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    final logo = compact ? 30.0 : 42.0;
    return Row(
      children: [
        Container(
          width: logo,
          height: logo,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.gold, width: 1.4),
          ),
          child: ClipOval(child: Image.memory(brandLogoBytes, fit: BoxFit.cover, gaplessPlayback: true)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(appTitle,
                style: ZikirFonts.sans(compact ? 16 : 18, weight: FontWeight.w600, color: p.title, height: 1.2)),
          ),
        ),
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
    );
  }
}

class _RowSpec {
  const _RowSpec(this.items, this.flexes, this.height);

  final List<int> items; // bölüm indeksleri
  final List<double> flexes; // kutuların göreli genişliği
  final double height; // satırın göreli yüksekliği
}

/// Bento yerleşimi: kısa adlar 3'lü, uzun adlar geniş kutuyla 2'li satırlarda toplanır.
List<_RowSpec> _layout(List<DuaSection> sec, bool landscape, double width) {
  final n = sec.length;
  final rows = <_RowSpec>[];
  if (n == 0) return rows;
  if (landscape) {
    for (var i = 0; i < n; i += 4) {
      final idx = [for (var j = i; j < i + 4 && j < n; j++) j];
      rows.add(_RowSpec(idx, [for (final _ in idx) 1.0], 1.0));
    }
    return rows;
  }
  int len(int k) => sec[k].title.length;
  rows.add(const _RowSpec([0], [1.0], 1.7)); // öne çıkan ilk kutu
  var i = 1;
  while (i < n) {
    final idx = <int>[];
    if (len(i) <= 14) {
      while (idx.length < 3 && i + idx.length < n && len(i + idx.length) <= 14) {
        idx.add(i + idx.length);
      }
      if (idx.length == 1 && i + 1 < n) idx.add(i + 1);
    } else {
      idx.add(i);
      if (i + 1 < n) idx.add(i + 1);
    }
    i += idx.length;
    final weights = [for (final k in idx) len(k).clamp(14, 40).toDouble()];
    final total = weights.fold(0.0, (a, b) => a + b);
    var lines = 1;
    for (var m = 0; m < idx.length; m++) {
      final inner = width * weights[m] / total - 32;
      final perLine = (inner / 6.6).clamp(4.0, 100.0);
      lines = math.max(lines, (len(idx[m]) / perLine).ceil());
    }
    rows.add(_RowSpec(idx, weights, (0.55 + 0.42 * lines).clamp(1.0, 2.2).toDouble()));
  }
  return rows;
}

class _Bento extends StatelessWidget {
  const _Bento({required this.sections, required this.landscape, required this.width});

  final List<DuaSection> sections;
  final bool landscape;
  final double width;

  @override
  Widget build(BuildContext context) {
    final rows = _layout(sections, landscape, width);
    const gap = 10.0;
    return Column(
      children: [
        for (final (i, r) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: gap),
          Expanded(
            flex: (r.height * 100).round(),
            child: Row(
              children: [
                for (final (j, idx) in r.items.indexed) ...[
                  if (j > 0) const SizedBox(width: gap),
                  Expanded(
                    flex: (r.flexes[j] * 100).round(),
                    child: _SectionTile(
                      section: sections[idx],
                      hero: !landscape && idx == 0,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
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
    final radius = BorderRadius.circular(hero ? 26 : 22);
    final base = p.tint(0xFF7DB356, strength: p.dark ? 0.2 : 0.15);
    final gradient = hero
        ? LinearGradient(colors: [p.heroA, p.heroB], begin: Alignment.topLeft, end: Alignment.bottomRight)
        : LinearGradient(
            colors: [Color.alphaBlend(const Color(0x26FFFFFF), base), base],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: p.dark
            ? null
            : const [BoxShadow(color: Color(0x1A3B4A20), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(gradient: gradient),
            child: InkWell(
              onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
              child: Padding(
                padding: EdgeInsets.all(hero ? 20 : 14),
                child: LayoutBuilder(
                  builder: (context, c) => Align(
                    alignment: Alignment.bottomLeft,
                    // Uzun adlar alt satıra kayar; yine sığmazsa kutuya sığacak kadar küçülür.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomLeft,
                      child: SizedBox(
                        width: c.maxWidth,
                        child: Text(
                          section.title,
                          style: ZikirFonts.sans(
                            hero ? 20 : 13.5,
                            weight: hero ? FontWeight.w500 : FontWeight.w400,
                            color: hero ? p.heroText : p.title,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
