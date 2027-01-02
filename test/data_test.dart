import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = jsonDecode(File('assets/data/duas.json').readAsStringSync()) as Map<String, dynamic>;
  final sections = data['sections'] as List;

  Iterable<Map<String, dynamic>> blocks(String type) sync* {
    for (final s in sections) {
      for (final c in (s as Map)['cards'] as List) {
        for (final b in (c as Map)['blocks'] as List) {
          if ((b as Map)['t'] == type) yield b.cast<String, dynamic>();
        }
      }
    }
  }

  test('okunuştaki vurgu renkleri Word ile birebir korunuyor', () {
    final chars = <String, int>{};
    for (final b in blocks('okunus')) {
      for (final r in b['runs'] as List) {
        final c = (r as Map)['c'] as String?;
        if (c != null) chars[c] = (chars[c] ?? 0) + (r['x'] as String).length;
      }
    }
    // İki AYRI renk olmalı: FF0000 (kalın harf) ve C00000 (ince harf); birleşmemeli.
    expect(chars.keys.toSet(), {'C00000', 'FF0000'});
    expect(chars['FF0000'], 523);
    expect(chars['C00000'], 231);
  });

  test('bölüm adları', () {
    final titles = [for (final s in sections) (s as Map)['title']];
    expect(titles, contains('Hamd Salâvat'));
    expect(titles.first, 'Namazdan Sonra Duâ'); // içeriği sonra eklenecek
    expect(titles, contains('İstek ve Dilek Duaları'));
  });

  test('Arapça bloklar var', () {
    expect(blocks('arabic').length, 103);
  });
}
