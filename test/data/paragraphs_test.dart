import 'dart:convert';
import 'dart:io';

import 'package:bible_reader/domain/entities/bible_entities.dart';
import 'package:bible_reader/features/content/application/content_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ParagraphStarts load() {
    final j = jsonDecode(
      File('assets/content/paragraphs.json').readAsStringSync(),
    ) as Map<String, Object?>;
    return {
      for (final e in j.entries)
        int.parse(e.key): {
          for (final part in (e.value! as String).split(';'))
            int.parse(part.split(':').first): {
              for (final v in part.split(':').last.split(',')) int.parse(v),
            },
        },
    };
  }

  List<Verse> verses(String tid, int book, int ch, int n) => [
    for (var v = 1; v <= n; v++)
      Verse(translationId: tid, ref: VerseRef(book, ch, v), text: 'Verš $v.'),
  ];

  test('celá kapitola BKR se rozdělí na odstavce', () {
    final starts = load();
    expect(starts.length, 66);
    // Jan 1: Slovo (1–9), přišel do světa (10–18), svědectví Jana (19…);
    // delší odstavce zhruba po pěti verších na konci věty.
    final paras = splitParagraphs(verses('BKR', 43, 1, 51), starts);
    expect(paras.length, greaterThan(8));
    expect([for (final p in paras.take(3)) p.first.ref.verse], [1, 5, 10]);
    expect(paras.every((p) => p.length <= 7), isTrue);
    expect(paragraphText(verses('BKR', 43, 1, 12), starts), contains('\n\n'));
  });

  test('zdroj s vlastními odstavci má přednost', () {
    final vs = [
      for (var v = 1; v <= 4; v++)
        Verse(
          translationId: 'B21',
          ref: VerseRef(43, 1, v),
          text: 'v$v',
          paragraph: v == 1 || v == 3,
        ),
    ];
    final paras = splitParagraphs(vs, const {});
    expect(paras.map((p) => p.length), [2, 2]);
  });
}
