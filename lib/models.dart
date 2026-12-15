import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

enum BlockType { title, info, arabic, okunus, meal }

BlockType _blockTypeOf(String name) =>
    BlockType.values.firstWhere((t) => t.name == name, orElse: () => BlockType.info);

/// Metnin bir parçası. [color] doluysa Word'deki vurgulu harfin ÖZGÜN rengidir
/// (kırmızı / koyu kırmızı) ve hiçbir koşulda değiştirilmez.
class RunSpan {
  const RunSpan(this.text, {this.color, this.aside = false});

  final String text;
  final Color? color;

  /// Mealdeki parantez içi açıklamalar (Word'de açık mavi).
  final bool aside;

  factory RunSpan.fromJson(Map<String, dynamic> j) {
    final hex = j['c'] as String?;
    return RunSpan(
      j['x'] as String,
      color: hex == null ? null : Color(int.parse('FF$hex', radix: 16)),
      aside: j['a'] == 1,
    );
  }
}

class DuaBlock {
  const DuaBlock(this.type, this.runs);

  final BlockType type;
  final List<RunSpan> runs;

  String get plainText => runs.map((r) => r.text).join();

  factory DuaBlock.fromJson(Map<String, dynamic> j) => DuaBlock(
        _blockTypeOf(j['t'] as String),
        [for (final r in j['runs'] as List) RunSpan.fromJson(r as Map<String, dynamic>)],
      );
}

class DuaCard {
  const DuaCard(this.blocks);

  final List<DuaBlock> blocks;

  String? get title {
    for (final b in blocks) {
      if (b.type == BlockType.title) return b.plainText;
    }
    return null;
  }

  /// Panoya kopyalanacak metin (başlık + Arapça + okunuş + meal).
  String get copyText => blocks.map((b) => b.plainText).join('\n\n');

  factory DuaCard.fromJson(Map<String, dynamic> j) =>
      DuaCard([for (final b in j['blocks'] as List) DuaBlock.fromJson(b as Map<String, dynamic>)]);
}

class DuaSection {
  const DuaSection({required this.id, required this.title, required this.cards});

  final String id;
  final String title;
  final List<DuaCard> cards;

  factory DuaSection.fromJson(Map<String, dynamic> j) => DuaSection(
        id: j['id'] as String,
        title: j['title'] as String,
        cards: [for (final c in j['cards'] as List) DuaCard.fromJson(c as Map<String, dynamic>)],
      );
}

class DuaLibrary {
  const DuaLibrary(this.sections);

  static const defaultAsset = 'assets/data/duas.json';

  final List<DuaSection> sections;

  int get cardCount => sections.fold(0, (a, s) => a + s.cards.length);

  factory DuaLibrary.parse(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return DuaLibrary([
      for (final s in map['sections'] as List) DuaSection.fromJson(s as Map<String, dynamic>),
    ]);
  }

  /// Host uygulamaya paket olarak eklenirse asset yolu
  /// 'packages/zikir_dua/assets/data/duas.json' olur.
  static Future<DuaLibrary> load([String asset = defaultAsset]) async =>
      DuaLibrary.parse(await rootBundle.loadString(asset));
}
