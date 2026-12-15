import 'package:flutter/material.dart';

/// Bölümlere ikon ve yumuşak bir vurgu rengi verir (liste daha canlı ve ayırt edilebilir olur).
class SectionStyle {
  const SectionStyle(this.icon, this.accent);

  final IconData icon;
  final int accent;

  static const _accents = [0xFF2FA58A, 0xFFE8A33D, 0xFFE0707A, 0xFF4F9BD9, 0xFF8E7CC3, 0xFF7DB356];

  static SectionStyle of(String id, int index) {
    final accent = _accents[index % _accents.length];
    IconData icon = Icons.bookmark_rounded;
    if (id.contains('gece')) {
      icon = Icons.nightlight_round;
    } else if (id.contains('hamd')) {
      icon = Icons.auto_awesome_rounded;
    } else if (id.contains('ismi')) {
      icon = Icons.stars_rounded;
    } else if (id.contains('tovbe')) {
      icon = Icons.spa_rounded;
    } else if (id == 'genel') {
      icon = Icons.menu_book_rounded;
    } else if (id == 'istek') {
      icon = Icons.volunteer_activism_rounded;
    } else if (id.contains('sikinti')) {
      icon = Icons.healing_rounded;
    } else if (id.contains('rizik')) {
      icon = Icons.savings_rounded;
    } else if (id == 'sifa') {
      icon = Icons.health_and_safety_rounded;
    } else if (id == 'zikir') {
      icon = Icons.all_inclusive_rounded;
    } else if (id.contains('sabah')) {
      icon = Icons.wb_twilight_rounded;
    } else if (id.contains('okunus')) {
      icon = Icons.translate_rounded;
    }
    return SectionStyle(icon, accent);
  }
}
