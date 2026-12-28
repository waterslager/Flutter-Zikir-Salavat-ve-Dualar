import 'package:flutter/material.dart';

import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/dua_card.dart';
import '../widgets/settings_sheet.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.section});

  final DuaSection section;

  @override
  Widget build(BuildContext context) {
    final settings = ReaderScope.of(context);
    final p = ZikirPalette.of(context);
    return Scaffold(
      backgroundColor: p.back,
      // Yan çevirmede çentik ve alt gezinme çubuğu alanına taşmamak için güvenli alan.
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: p.back,
              foregroundColor: p.onBack,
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
            // Başlık gövdede (uzun adlar tam sığsın diye alt satıra kayar).
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Text(
                  section.title,
                  style: ZikirFonts.sans(14, weight: FontWeight.w500, color: p.onBack, height: 1.25),
                ),
              ),
            ),
            if (section.cards.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Bu bölümün duâları yakında eklenecek.',
                      textAlign: TextAlign.center,
                      style: ZikirFonts.sans(14, color: p.onBack, weight: FontWeight.w500),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                sliver: SliverList.separated(
                  itemCount: section.cards.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => DuaCardView(card: section.cards[i], number: i + 1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
