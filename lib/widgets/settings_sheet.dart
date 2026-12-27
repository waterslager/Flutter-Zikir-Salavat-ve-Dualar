import 'package:flutter/material.dart';

import '../settings.dart';
import '../theme.dart';
import 'color_legend.dart';

void showReaderSettings(BuildContext context) {
  final settings = ReaderScope.read(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ListenableBuilder(
      listenable: settings,
      builder: (_, __) => Theme(
        data: ZikirTheme.build(dark: settings.dark),
        child: _SettingsBody(settings: settings),
      ),
    ),
  );
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody({required this.settings});

  final ReaderSettings settings;

  @override
  Widget build(BuildContext context) {
    final p = ZikirPalette.of(context);
    return Material(
      color: p.card,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Okuma ayarları',
                  style: ZikirFonts.sans(18, weight: FontWeight.w700, color: p.title)),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Türkçe okunuşu göster'),
                value: settings.showOkunus,
                onChanged: (v) => settings.showOkunus = v,
              ),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                        value: true, label: Text('Koyu'), icon: Icon(Icons.dark_mode_rounded)),
                    ButtonSegment(
                        value: false, label: Text('Açık'), icon: Icon(Icons.light_mode_rounded)),
                  ],
                  selected: {settings.dark},
                  onSelectionChanged: (v) => settings.dark = v.first,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.text_decrease_rounded, size: 20),
                  Expanded(
                    child: Slider(
                      value: settings.scale,
                      min: 0.7,
                      max: 1.8,
                      divisions: 22,
                      label: '%${(settings.scale * 100).round()}',
                      onChanged: (v) => settings.scale = v,
                    ),
                  ),
                  const Icon(Icons.text_increase_rounded, size: 24),
                ],
              ),
              const SizedBox(height: 4),
              Text('Türkçe yazı tipi', style: ZikirFonts.sans(13, color: p.info, height: 1.3)),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Plus Jakarta')),
                    ButtonSegment(value: true, label: Text('Google Sans Flex')),
                  ],
                  selected: {settings.flex},
                  onSelectionChanged: (v) => settings.flex = v.first,
                ),
              ),
              const SizedBox(height: 10),
              Text('Türkçe yazı biçimi', style: ZikirFonts.sans(13, color: p.info, height: 1.3)),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Düz')),
                    ButtonSegment(value: true, label: Text('İtalik')),
                  ],
                  selected: {settings.italic},
                  onSelectionChanged: (v) => settings.italic = v.first,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('İnce harflerin altını çiz'),
                value: settings.underline,
                onChanged: (v) => settings.underline = v,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mealleri göster'),
                value: settings.showMeal,
                onChanged: (v) => settings.showMeal = v,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kaynak ve açıklama notlarını göster'),
                value: settings.showInfo,
                onChanged: (v) => settings.showInfo = v,
              ),
              const SizedBox(height: 6),
              Text('Renk rehberi',
                  style: ZikirFonts.sans(14, weight: FontWeight.w800, color: p.title)),
              const SizedBox(height: 8),
              const ColorLegend(),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: settings.reset, child: const Text('Varsayılana dön')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
