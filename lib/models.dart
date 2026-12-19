import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

enum BlockType { title, source, info, arabic, okunus, meal, divider }

BlockType _blockTypeOf(String name) =>
    BlockType.values.firstWhere((t) => t.name == name, orElse: () => BlockType.info);

/// Metnin bir parçası. [color] doluysa Word'deki vurgulu harfin ÖZGÜN rengidir
/// (kırmızı / koyu kırmızı) ve hiçbir koşulda değiştirilmez.
class RunSpan {
  const RunSpan(this.text,
      {this.color, this.aside = false, this.plain = false, this.green = false, this.italic = false});

  final String text;
  final Color? color;

  /// Mealdeki parantez içi açıklamalar (Word'de açık mavi).
  final bool aside;

  /// İki tonlu metinlerde "düz" ton (okunuşta yeşil yerine normal yazı rengi).
  final bool plain;

  /// İki tonlu metinde yeşil ton.
  final bool green;

  /// Word'de italik olan parça (italik bilgisi Word'den aynen gelir).
  final bool italic;

  factory RunSpan.fromJson(Map<String, dynamic> j) {
    final hex = j['c'] as String?;
    return RunSpan(
      j['x'] as String,
      color: hex == null ? null : Color(int.parse('FF$hex', radix: 16)),
      aside: j['a'] == 1,
      plain: j['p'] == 1,
      green: j['g'] == 1,
      italic: j['i'] == 1,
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
        [for (final r in (j['runs'] as List? ?? const [])) RunSpan.fromJson(r as Map<String, dynamic>)],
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

  String? get source {
    for (final b in blocks) {
      if (b.type == BlockType.source) return b.plainText;
    }
    return null;
  }

  /// Panoya kopyalanacak metin (başlık + Arapça + okunuş + meal).
  String get copyText =>
      blocks.where((b) => b.type != BlockType.divider).map((b) => b.plainText).join('\n\n');

  factory DuaCard.fromJson(Map<String, dynamic> j) =>
      DuaCard([for (final b in j['blocks'] as List) DuaBlock.fromJson(b as Map<String, dynamic>)]);
}

class DuaSection {
  const DuaSection(
      {required this.id, required this.title, required this.cards, this.placeholder = false});

  final String id;
  final String title;
  final List<DuaCard> cards;

  /// İçeriği henüz eklenmemiş bölüm (ana ekranda görünür, içi "yakında" der).
  final bool placeholder;

  factory DuaSection.fromJson(Map<String, dynamic> j) => DuaSection(
        id: j['id'] as String,
        title: j['title'] as String,
        cards: [for (final c in j['cards'] as List) DuaCard.fromJson(c as Map<String, dynamic>)],
        placeholder: j['placeholder'] == true,
      );
}

class DailyPick {
  const DailyPick(this.section, this.card);

  final DuaSection section;
  final DuaCard card;
}

class DuaLibrary {
  const DuaLibrary(this.sections);

  static const defaultAsset = 'assets/data/duas.json';

  final List<DuaSection> sections;

  int get cardCount => sections.fold(0, (a, s) => a + s.cards.length);

  /// Günün duâsı: tarihe göre sabit seçilir (aynı gün hep aynı duâ).
  DailyPick? dailyPick(DateTime now) {
    final pool = <DailyPick>[];
    for (final s in sections) {
      if (s.id == 'okunus-rehberi') continue;
      for (final c in s.cards) {
        final ok = c.blocks.where((b) => b.type == BlockType.okunus);
        final hasMeal = c.blocks.any((b) => b.type == BlockType.meal);
        if (c.title != null && ok.isNotEmpty && hasMeal && ok.first.plainText.length <= 200) {
          pool.add(DailyPick(s, c));
        }
      }
    }
    if (pool.isEmpty) return null;
    final day = now.difference(DateTime(now.year, 1, 1)).inDays;
    return pool[(day + now.year) % pool.length];
  }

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
