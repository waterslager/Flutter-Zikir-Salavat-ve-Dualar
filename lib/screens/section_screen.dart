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
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(
              section.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ZikirFonts.sans(17, weight: FontWeight.w800, color: p.title, height: 1.15),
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
          if (section.cards.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Bu bölümün duâları yakında eklenecek.',
                    textAlign: TextAlign.center,
                    style: ZikirFonts.sans(16, color: p.info, weight: FontWeight.w600),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 28),
              sliver: SliverList.separated(
                itemCount: section.cards.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => DuaCardView(card: section.cards[i]),
              ),
            ),
        ],
      ),
    );
  }
}
