import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../domain/entities/bible_entities.dart';
import '../../../domain/entities/content_entities.dart';
import '../../../domain/services/versification.dart';

Future<Map<String, Object?>> _loadJson(String name) async {
  final bytes = await rootBundle.load('assets/content/$name');
  return jsonDecode(utf8.decode(bytes.buffer.asUint8List()))
      as Map<String, Object?>;
}

/// Verše do situací.
final situationsProvider =
    FutureProvider<(List<SituationGroup>, List<Situation>)>((ref) async {
      final j = await _loadJson('situations.json');
      return (
        [
          for (final g
              in (j['groups']! as List<Object?>).cast<Map<String, Object?>>())
            SituationGroup(g['id'] as String, g['name'] as String),
        ],
        [
          for (final s in j['situations']! as List<Object?>)
            Situation.fromJson(s! as Map<String, Object?>),
        ],
      );
    });

/// Text biblického místa v daném překladu (převod číslování).
final passageTextProvider = FutureProvider.autoDispose
    .family<List<Verse>, (String, Passage)>((ref, key) async {
      final (translationId, p) = key;
      final repo = ref.watch(bibleRepositoryProvider);
      if (p.wholeChapter) {
        final first = Versification.fromCanonical(p.start, translationId);
        return repo.getChapter(translationId, p.bookId, first.chapter);
      }
      final a = Versification.fromCanonical(p.start, translationId);
      final b = Versification.fromCanonical(
        VerseRef(p.bookId, p.endChapter, p.end),
        translationId,
      );
      final verses = <Verse>[];
      for (var c = a.chapter; c <= b.chapter; c++) {
        for (final v in await repo.getChapter(translationId, p.bookId, c)) {
          final after = c > a.chapter || v.number >= a.verse;
          final before = c < b.chapter || v.number <= b.verse;
          if (after && before) verses.add(v);
        }
      }
      return verses;
    });

/// Kde začínají odstavce: kniha → kapitola → verše (kanonické číslování,
/// bez veršů 1). Pro zdroje bez vlastního členění (BKR) – viz
/// tool/build_paragraphs.py.
typedef ParagraphStarts = Map<int, Map<int, Set<int>>>;

final paragraphStartsProvider = FutureProvider<ParagraphStarts>((ref) async {
  final j = await _loadJson('paragraphs.json');
  return {
    for (final MapEntry(:key, :value) in j.entries)
      int.parse(key): {
        for (final part in (value! as String).split(';'))
          if (part.isNotEmpty)
            int.parse(part.split(':').first): {
              for (final v in part.split(':').last.split(',')) int.parse(v),
            },
      },
  };
});

/// Rozdělí verše na odstavce: podle vlastního členění zdroje, jinak
/// podle [starts]. Nová kapitola vždy začíná nový odstavec.
List<List<Verse>> splitParagraphs(List<Verse> verses, ParagraphStarts? starts) {
  // Zdroj s vlastním členěním má u některých veršů paragraph = false.
  final own = verses.any((v) => !v.paragraph);
  final out = <List<Verse>>[];
  for (final (i, v) in verses.indexed) {
    final bool start;
    if (i == 0 || v.ref.chapter != verses[i - 1].ref.chapter) {
      start = true;
    } else if (own) {
      start = v.paragraph;
    } else {
      final c = Versification.toCanonical(v.ref, v.translationId);
      start = starts?[c.bookId]?[c.chapter]?.contains(c.verse) ?? false;
    }
    if (start) out.add([]);
    out.last.add(v);
  }
  return [for (final p in out) ..._chunk(p)];
}

/// Dlouhý odstavec rozdělí zhruba po pěti verších – vždy na konci věty,
/// aby se celá kapitola dobře četla (při kázání i v přípravě).
List<List<Verse>> _chunk(List<Verse> p) {
  const max = 6;
  if (p.length <= max) return [p];
  final sentenceEnd = RegExp(r'[.!?…][)“”"’»]*\s*$');
  final out = <List<Verse>>[[]];
  for (final (i, v) in p.indexed) {
    final cur = out.last;
    final left = p.length - i;
    // Po 4–6 verších zalomit, končí-li předchozí verš větu; nejpozději
    // po 7. Na konci nenechat osamocený verš nebo dva.
    final canBreak =
        cur.length >= 4 &&
        left >= 3 &&
        (sentenceEnd.hasMatch(cur.last.text) || cur.length >= max + 1);
    if (canBreak) out.add([]);
    out.last.add(v);
  }
  return out;
}

/// Text veršů po odstavcích (oddělené prázdným řádkem).
String paragraphText(List<Verse> verses, ParagraphStarts? starts) =>
    splitParagraphs(verses, starts)
        .map((p) => p.map((v) => v.text.replaceAll('\n', ' ')).join(' '))
        .join('\n\n');

/// Medailony biblických postav.
final peopleProvider = FutureProvider<List<BiblePerson>>((ref) async {
  final j = await _loadJson('people.json');
  return [
    for (final p
        in (j['people']! as List<Object?>).cast<Map<String, Object?>>())
      BiblePerson.fromJson(p),
  ];
});

/// Harmonie evangelií.
final harmonyProvider = FutureProvider<List<HarmonyPeriod>>((ref) async {
  final j = await _loadJson('harmony.json');
  return [
    for (final p
        in (j['periods']! as List<Object?>).cast<Map<String, Object?>>())
      HarmonyPeriod(p['name']! as String, [
        for (final e
            in (p['events']! as List<Object?>).cast<Map<String, Object?>>())
          HarmonyEvent.fromJson(e),
      ]),
  ];
});

/// Aplikační poznámky.
final notesProvider = FutureProvider<List<AppNote>>((ref) async {
  final j = await _loadJson('notes.json');
  return [
    for (final n in (j['notes']! as List<Object?>).cast<Map<String, Object?>>())
      AppNote.fromJson(n),
  ];
});

/// Tabulky a přehledy.
final tablesProvider = FutureProvider<List<ContentTable>>((ref) async {
  final j = await _loadJson('tables.json');
  return [
    for (final t
        in (j['tables']! as List<Object?>).cast<Map<String, Object?>>())
      ContentTable.fromJson(t),
  ];
});

/// Biblická témata: (kategorie (id, název), témata).
final topicsProvider =
    FutureProvider<(List<(String, String)>, List<BibleTopic>)>((ref) async {
      final j = await _loadJson('topics.json');
      return (
        [
          for (final c
              in (j['categories']! as List<Object?>)
                  .cast<Map<String, Object?>>())
            (c['id']! as String, c['name']! as String),
        ],
        [
          for (final t in j['topics']! as List<Object?>)
            BibleTopic.fromJson(t! as Map<String, Object?>),
        ],
      );
    });

/// Studijní kurzy.
final coursesProvider = FutureProvider<List<StudyCourse>>((ref) async {
  final j = await _loadJson('courses.json');
  return [
    for (final c in j['courses']! as List<Object?>)
      StudyCourse.fromJson(c! as Map<String, Object?>),
  ];
});

/// Biblický kvíz: (kategorie (id, název), otázky).
final quizProvider =
    FutureProvider<(List<(String, String)>, List<QuizQuestion>)>((ref) async {
      final j = await _loadJson('quiz.json');
      return (
        [
          for (final c
              in (j['categories']! as List<Object?>)
                  .cast<Map<String, Object?>>())
            (c['id']! as String, c['name']! as String),
        ],
        [
          for (final x in j['questions']! as List<Object?>)
            QuizQuestion.fromJson(x! as Map<String, Object?>),
        ],
      );
    });

/// Církevní rok: (doby podle id, svátky podle id).
final churchYearProvider =
    FutureProvider<(Map<String, ChurchYearItem>, Map<String, ChurchYearItem>)>((
      ref,
    ) async {
      final j = await _loadJson('church_year.json');
      Map<String, ChurchYearItem> items(String key) => {
        for (final x in j[key]! as List<Object?>)
          (x! as Map<String, Object?>)['id']! as String:
              ChurchYearItem.fromJson(x as Map<String, Object?>),
      };
      return (items('seasons'), items('feasts'));
    });

/// Červené nitě Bible.
final threadsProvider = FutureProvider<List<BibleThread>>((ref) async {
  final j = await _loadJson('threads.json');
  return [
    for (final t in j['threads']! as List<Object?>)
      BibleThread.fromJson(t! as Map<String, Object?>),
  ];
});

/// Velký příběh Bible po obdobích.
final storyProvider = FutureProvider<List<StoryEra>>((ref) async {
  final j = await _loadJson('story.json');
  return [
    for (final e in j['eras']! as List<Object?>)
      StoryEra.fromJson(e! as Map<String, Object?>),
  ];
});

/// Příběhy pro myšlenkovou mapu.
final storiesProvider = FutureProvider<List<BibleStory>>((ref) async {
  final j = await _loadJson('stories.json');
  return [
    for (final s in j['stories']! as List<Object?>)
      BibleStory.fromJson(s! as Map<String, Object?>),
  ];
});

/// Souhrn křížových odkazů pro obloukový graf.
final connectionsProvider = FutureProvider<BibleConnections>((ref) async {
  return BibleConnections.fromJson(await _loadJson('connections.json'));
});

/// Zamyšlení ke kapitolám (kanonické číslování): kniha → kapitoly.
final reflectionsProvider = FutureProvider<Map<int, List<ChapterReflection>>>((
  ref,
) async {
  final j = await _loadJson('reflections.json');
  return {
    for (final e in (j['books']! as Map<String, Object?>).entries)
      int.parse(e.key): [
        for (final r in e.value! as List<Object?>)
          if ((r! as List<Object?>).cast<String>() case [
            final f,
            final o,
            final u,
            final l,
          ])
            ChapterReflection(f, o, u, l),
      ],
  };
});
