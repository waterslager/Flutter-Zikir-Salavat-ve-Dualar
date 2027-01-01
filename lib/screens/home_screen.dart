import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../brand_logo.dart';
import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/settings_sheet.dart';
import 'section_screen.dart';

const appTitle = 'Zikir Salavat ve Dualar';

// Yalnızca açılış sayfasının renkleri; bölüm sayfaları ZikirPalette kullanmaya devam eder.
const _back = Color(0xFF101C18);
const _tile = Color(0xFF182B25);
const _cream = Color(0xFFF5EEDC);

const _bars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: _back,
  systemNavigationBarDividerColor: _back,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

/// Ana sayfa: üstte logo + ad, altında iki sütunlu eşit genişlikte bölüm kutuları.
/// Her satırın yüksekliği en uzun ada göre kendiliğinden artar; yazı kesilmez.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.library});

  final DuaLibrary library;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    final p = ZikirPalette.of(context); // yalnızca logo çerçevesinin altın rengi
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _bars,
      child: Scaffold(
      backgroundColor: _back,
      appBar: AppBar(
        backgroundColor: _back,
        foregroundColor: _cream,
        systemOverlayStyle: _bars,
        titleTextStyle: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w600, color: _cream),
        titleSpacing: 12,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: p.gold, width: 1.4),
              ),
              child: ClipOval(child: Image.memory(brandLogoBytes, fit: BoxFit.cover, gaplessPlayback: true)),
            ),
          ),
        ),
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
          const SizedBox(width: 4),
        ],
      ),
      // Yan çevirmede çentik ve alt gezinme çubuğu alanına taşmamak için güvenli alan.
      body: SafeArea(
        top: false,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: (library.sections.length + 1) ~/ 2,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, row) {
            final i = row * 2;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _SectionTile(section: library.sections[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < library.sections.length
                        ? _SectionTile(section: library.sections[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section});

  final DuaSection section;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _tile,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => pushZikirPage(context, (_) => SectionScreen(section: section)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                section.title,
                style: GoogleFonts.inter(fontSize: 16, height: 1.3, fontWeight: FontWeight.w500, color: _cream),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
