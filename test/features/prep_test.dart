import 'dart:convert';

import 'package:bible_reader/core/providers.dart';
import 'package:bible_reader/domain/entities/bible_entities.dart';
import 'package:bible_reader/domain/entities/content_entities.dart';
import 'package:bible_reader/domain/entities/user_entities.dart';
import 'package:bible_reader/features/prep/application/prep_controller.dart';
import 'package:bible_reader/features/prep/presentation/prep_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bible_reader/data/preferences/app_preferences.dart';

void main() {
  final books = [
    for (var i = 1; i <= 66; i++)
      Book(
        id: i,
        osis: 'B$i',
        name: i == 43 ? 'Jan' : (i == 45 ? 'Římanům' : 'Kniha $i'),
        abbreviation: i == 43 ? 'J' : (i == 45 ? 'Ř' : 'K$i'),
        testament: i < 40 ? Testament.oldTestament : Testament.newTestament,
      ),
  ];

  test('odkaz v přípravě: kapitola, verš i rozsah', () {
    final ch = parsePassageInput('J 3', books)!;
    expect((ch.bookId, ch.chapter, ch.wholeChapter), (43, 3, true));
    final v = parsePassageInput('J 3,16', books)!;
    expect((v.verse, v.end), (16, 16));
    final r = parsePassageInput('Ř 8,28-39', books)!;
    expect((r.bookId, r.chapter, r.verse, r.end), (45, 8, 28, 39));
    expect(parsePassageInput('nesmysl', books), isNull);
  });

  Future<ProviderContainer> container() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPreferences(await SharedPreferences.getInstance());
    final c = ProviderContainer(
      overrides: [appPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('příprava: šablona, bloky, přesun, uložení a záloha', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(
      title: 'Dobrý pastýř',
      kind: PrepKind.sermon,
      passages: const [Passage(43, 10, 1, 18), Passage(19, 23, 0, 0)],
    );
    // Hlavní texty + osnova kázání.
    expect(prep.blocks.take(2).map((b) => b.kind), [
      PrepBlockKind.verse,
      PrepBlockKind.verse,
    ]);
    expect(
      prep.blocks.where((b) => b.kind == PrepBlockKind.heading),
      hasLength(prepTemplates[PrepKind.sermon]!.length),
    );
    final note = ctrl.addBlock(
      prep.id,
      PrepBlockKind.note,
      text: 'Ovce znají hlas',
    );
    expect(ctrl.byId(prep.id)!.blocks.last.id, note.id);
    ctrl.moveBlock(prep.id, ctrl.byId(prep.id)!.blocks.length - 1, 0);
    expect(ctrl.byId(prep.id)!.blocks.first.id, note.id);
    ctrl.removeBlock(prep.id, note.id);
    expect(ctrl.byId(prep.id)!.blocks.any((b) => b.id == note.id), isFalse);

    // Uloženo v nastavení a obnovitelné ze zálohy.
    final saved = c.read(appPreferencesProvider).preps;
    expect(saved, hasLength(1));
    final restored = Prep.fromJson(jsonDecode(saved.single));
    expect(restored!.title, 'Dobrý pastýř');
    expect(restored.passages.map((p) => p.end), [18, 0]);
    final exported = ctrl.exportList();
    ctrl.remove(prep.id);
    expect(c.read(prepProvider), isEmpty);
    expect(ctrl.importList(exported), 1);
    expect(ctrl.importList(exported), 0, reason: 'bez duplicit');
  });

  test('příprava: psaní do bodu a vkládání do bodu osnovy', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(kind: PrepKind.sermon);
    final headings = prep.blocks;
    expect(headings.first.hint, isNotEmpty);
    // Do 1. bodu: poznámka a verš se vloží na konec bodu, před 2. bod.
    final first = headings[1];
    final note = ctrl.addBlock(prep.id, PrepBlockKind.note, section: first.id);
    final verse = ctrl.addBlock(
      prep.id,
      PrepBlockKind.verse,
      passage: const Passage(43, 10, 11, 11),
      section: first.id,
    );
    final ids = ctrl.byId(prep.id)!.blocks.map((b) => b.id).toList();
    expect(ids.sublist(1, 5), [first.id, note.id, verse.id, headings[2].id]);
    // Za konkrétní blok.
    final q = ctrl.addBlock(prep.id, PrepBlockKind.question, after: note.id);
    expect(ctrl.byId(prep.id)!.blocks[3].id, q.id);
    // Puštěné tažením před blok (verš s poznámkou z deníku jako komentářem).
    final dropped = ctrl.addBlock(
      prep.id,
      PrepBlockKind.verse,
      passage: const Passage(19, 23, 1, 2),
      text: 'Moje poznámka',
      before: note.id,
    );
    final order = ctrl.byId(prep.id)!.blocks.map((b) => b.id).toList();
    expect(order.indexOf(dropped.id), order.indexOf(note.id) - 1);
    expect(dropped.text, 'Moje poznámka');
    // Text pod bodem se uloží.
    ctrl.updateBlock(prep.id, first.copyWith(body: 'Ježíš zná své ovce'));
    final json = jsonEncode(ctrl.byId(prep.id)!.toJson());
    final back = Prep.fromJson(jsonDecode(json))!;
    expect(back.blocks[1].body, 'Ježíš zná své ovce');
    expect(back.words, greaterThan(3));
  });

  test('psaní: změna se promítne po pauze a nic se neztratí', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(kind: PrepKind.sermon);
    final first = prep.blocks.first;
    // Psaní: stav (a tedy překreslení) až po krátké pauze.
    ctrl.updateBlock(prep.id, first.copyWith(text: 'Ahoj'), typing: true);
    expect(c.read(prepProvider).single.blocks.first.text, first.text);
    // Úprava ze starší verze bloku (změna druhu) text nepřepíše.
    ctrl.updateBlock(prep.id, first.copyWith(kind: PrepBlockKind.note));
    final now = c.read(prepProvider).single.blocks.first;
    expect((now.text, now.kind), ('Ahoj', PrepBlockKind.note));
    // Hlavička (verze, kterou naposledy vykreslila) nepřepíše rozepsaný
    // blok.
    ctrl.updateBlock(prep.id, now.copyWith(text: 'Ahoj světe'), typing: true);
    final shown = c.read(prepProvider).single;
    ctrl.update(shown.copyWith(kind: PrepKind.youth));
    expect(c.read(prepProvider).single.blocks.first.text, 'Ahoj světe');
    ctrl.setTitle(prep.id, 'Nový');
    expect(c.read(prepProvider).single.title, isNot('Nový'));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(c.read(prepProvider).single.title, 'Nový');
  });

  test('mapa osnovy: přesun bloků a celých bodů', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(
      kind: PrepKind.sermon,
      passages: const [Passage(43, 10, 1, 18)],
    );
    final heads = prep.blocks
        .where((b) => b.kind == PrepBlockKind.heading)
        .toList();
    final verse = prep.blocks.first;
    final note = ctrl.addBlock(
      prep.id,
      PrepBlockKind.note,
      section: heads[0].id,
    );
    List<int> ids() => [for (final b in ctrl.byId(prep.id)!.blocks) b.id];
    // Verš z úvodu na konec 2. bodu.
    ctrl.moveBlockTo(prep.id, verse.id, section: heads[1].id);
    expect(ids().indexOf(verse.id), ids().indexOf(heads[2].id) - 1);
    // Poznámka před verš.
    ctrl.moveBlockTo(prep.id, note.id, before: verse.id);
    expect(ids().indexOf(note.id), ids().indexOf(verse.id) - 1);
    // 2. bod i s obsahem na začátek, pak na konec.
    ctrl.moveSection(prep.id, heads[1].id, before: heads[0].id);
    expect(ids().take(3), [heads[1].id, note.id, verse.id]);
    ctrl.moveSection(prep.id, heads[1].id);
    expect(ids().sublist(ids().length - 3), [heads[1].id, note.id, verse.id]);
    // Zpět do úvodu (před první bod).
    ctrl.moveBlockTo(prep.id, verse.id, section: null);
    expect(ids().first, verse.id);
  });

  test('dřívější přípravy se stejným textem a série', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final a = ctrl.create(title: 'A', passages: const [Passage(48, 1, 0, 0)]);
    final b = ctrl.create(title: 'B', template: false);
    ctrl.addBlock(
      b.id,
      PrepBlockKind.verse,
      passage: const Passage(48, 1, 6, 9),
      text: 'Jiné evangelium',
    );
    final now = ctrl.create(title: 'Nová');
    final uses = passageUses(
      c.read(prepProvider),
      now.id,
      const Passage(48, 1, 8, 8),
    );
    expect(uses.map((u) => (u.$1.title, u.$2)), {
      ('A', ''),
      ('B', 'Jiné evangelium'),
    });
    ctrl.setSeries(a.id, 'Galatským');
    ctrl.setSeries(now.id, 'Galatským ');
    final all = c.read(prepProvider);
    expect(prepSeriesNames(all), ['Galatským']);
    final series = seriesPreps(all, 'Galatským');
    expect(series.map((p) => p.title), ['A', 'Nová']);
    expect(nextSeriesPassage(series, (_) => 6), const Passage(48, 2, 0, 0));
    final json = jsonEncode(ctrl.byId(a.id)!.toJson());
    expect(Prep.fromJson(jsonDecode(json))!.series, 'Galatským');
  });

  test('starší záloha s jedním hlavním textem', () {
    final p = Prep.fromJson({
      'id': 1,
      'title': 'x',
      'ref': [43, 3, 16, 16, 3],
      'blocks': <Object>[],
    })!;
    expect(p.passages.single.verse, 16);
  });

  test('kázání: více bloků na jedné obrazovce', () {
    const h1 = PrepBlock(id: 1, kind: PrepBlockKind.heading, text: 'Bod 1');
    const n1 = PrepBlock(id: 2, kind: PrepBlockKind.note, text: 'a');
    const q1 = PrepBlock(
      id: 3,
      kind: PrepBlockKind.question,
      text: 'b',
      withPrevious: true,
    );
    const h2 = PrepBlock(id: 4, kind: PrepBlockKind.heading, text: 'Bod 2');
    const n2 = PrepBlock(
      id: 5,
      kind: PrepBlockKind.note,
      text: 'c',
      withPrevious: true,
    );
    final blocks = [h1, n1, q1, h2, n2];
    List<List<int>> ids(PrepSlideMode m) => [
      for (final g in prepSlides(blocks, m)) [for (final b in g) b.id],
    ];
    expect(ids(PrepSlideMode.custom), [
      [1],
      [2, 3],
      [4, 5],
    ]);
    // Spojené bloky zůstávají spolu v každém režimu.
    expect(ids(PrepSlideMode.single), ids(PrepSlideMode.custom));
    expect(ids(PrepSlideMode.sections), [
      [1, 2, 3],
      [4, 5],
    ]);
    // Nastavení se uloží do zálohy.
    expect(PrepBlock.fromJson(q1.toJson())!.withPrevious, isTrue);
    expect(PrepBlock.fromJson(n1.toJson())!.withPrevious, isFalse);
    expect(n1.copyWith(text: 'x').withPrevious, isFalse);
    expect(q1.copyWith(text: 'x').withPrevious, isTrue);
  });

  test('kázání: rozvržení Bible vlevo, poznámky vpravo', () {
    const p = Passage(43, 3, 16, 16);
    const h = PrepBlock(id: 1, kind: PrepBlockKind.heading, text: 'Bod');
    const v = PrepBlock(id: 2, kind: PrepBlockKind.verse, passage: p);
    const n = PrepBlock(id: 3, kind: PrepBlockKind.note, text: 'a');
    const q = PrepBlock(
      id: 4,
      kind: PrepBlockKind.question,
      text: 'b',
      place: PrepPlace.full,
    );
    String show(PrepLayout l) => prepRows([h, v, n, q], l)
        .map(
          (r) =>
              '${r.left.map((b) => b.id).join()}|'
              '${r.right.map((b) => b.id).join()}',
        )
        .join(' ');
    expect(show(PrepLayout.versesLeft), '1| 2|3 4|');
    expect(show(PrepLayout.versesRight), '1| 3|2 4|');
    expect(show(PrepLayout.stacked), '1| 2| 3| 4|');
    // Vlastní místo bloku má přednost a uloží se.
    final left = n.copyWith(place: PrepPlace.left);
    expect(prepPlaceOf(left, PrepLayout.versesLeft), PrepPlace.left);
    expect(PrepBlock.fromJson(left.toJson())!.place, PrepPlace.left);
    expect(PrepBlock.fromJson(n.toJson())!.place, PrepPlace.auto);
  });

  test('kázání: překlady, ruční rozmístění a klepnutí se uloží', () {
    const p = Passage(43, 3, 16, 16);
    final b = const PrepBlock(id: 7, kind: PrepBlockKind.verse, passage: p)
        .copyWith(
          translations: ['bkr', 'cep'],
          parallel: true,
          frame: () => const PrepFrame(0.1, 0.2, 0.5, 0.3),
          step: 2,
          zoom: 1.3,
        );
    final r = PrepBlock.fromJson(jsonDecode(jsonEncode(b.toJson())))!;
    expect(r.translations, ['bkr', 'cep']);
    expect(r.parallel, isTrue);
    expect(r.frame, const PrepFrame(0.1, 0.2, 0.5, 0.3));
    expect(r.step, 2);
    expect(r.zoom, closeTo(1.3, 1e-9));
    // Zrušení ručního místa.
    expect(r.copyWith(frame: () => null).frame, isNull);
    expect(r.copyWith(text: 'x').frame, isNotNull);
    // Rámeček nevyjede z plochy.
    final f = const PrepFrame(0.8, 0.8, 0.3, 0.3).moved(0, 0);
    expect(f.x + f.w, lessThanOrEqualTo(1));
    expect(const PrepFrame(0.5, 0.5, 0.2, 0.2).moved(0.9, 0.9).x, 0.8);
    expect(const PrepFrame(0.5, 0.5, 0.2, 0.2).resized(1, 1).w, 0.5);
  });

  test('kázání: výchozí rozmístění podle rozvržení', () {
    const p = Passage(43, 3, 16, 16);
    const h = PrepBlock(id: 1, kind: PrepBlockKind.heading, text: 'Bod');
    const v = PrepBlock(id: 2, kind: PrepBlockKind.verse, passage: p);
    const n = PrepBlock(id: 3, kind: PrepBlockKind.note, text: 'a');
    final f = defaultFrames([h, v, n], PrepLayout.versesLeft);
    expect(f[1]!.w, greaterThan(0.9));
    expect(f[2]!.x, lessThan(f[3]!.x));
    expect(f[2]!.y, f[3]!.y);
    expect(f[1]!.y, lessThan(f[2]!.y));
    for (final r in f.values) {
      expect(r.x + r.w, lessThanOrEqualTo(1.0001));
      expect(r.y + r.h, lessThanOrEqualTo(1.0001));
    }
  });

  test('přenos přípravy na jiné zařízení: soubor, nahrazení, kopie', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'Boží láska', template: false);
    ctrl.addBlock(prep.id, PrepBlockKind.note, text: 'Z počítače');
    final sent = ctrl.byId(prep.id)!;
    final file = jsonDecode(jsonEncode(prepFileJson(sent)));
    expect(prepFileName(sent, 'json'), 'bozi-laska.json');

    // Na tabletu zatím není → načte se se stejným id.
    ctrl.remove(prep.id);
    final parsed = parsePrepFile(file);
    expect(parsed.single.blocks.single.text, 'Z počítače');
    ctrl.importPrep(parsed.single, replace: true);
    expect(ctrl.byId(prep.id)!.title, 'Boží láska');

    // Novější verze ze souboru stejnou přípravu nahradí…
    final newer = parsed.single.copyWith(title: 'Boží láska 2');
    ctrl.importPrep(newer, replace: true);
    expect(c.read(prepProvider), hasLength(1));
    expect(ctrl.byId(prep.id)!.title, 'Boží láska 2');
    // …nebo se uloží jako kopie vedle.
    final copy = ctrl.importPrep(parsed.single, replace: false);
    expect(c.read(prepProvider), hasLength(2));
    expect(copy.id, isNot(prep.id));
    expect(copy.title, 'Boží láska (kopie)');

    // Ze zálohy aplikace se vezmou všechny přípravy; nesmysl nic.
    expect(parsePrepFile({'preps': ctrl.exportList()}), hasLength(2));
    expect(parsePrepFile({'foo': 1}), isEmpty);
    expect(parsePrepFile('x'), isEmpty);
  });

  test('kázání: rozmístění platí jen pro obrazovku, pro kterou vzniklo', () {
    const a = PrepBlock(id: 1, kind: PrepBlockKind.note, text: 'a');
    const b = PrepBlock(id: 2, kind: PrepBlockKind.note, text: 'b');
    // Rozmístěno, když byl blok sám na obrazovce (přes celou plochu)…
    final alone = a.copyWith(
      frame: () => const PrepFrame(0.03, 0.03, 0.94, 0.94),
      frameKey: prepSlideKey([a]),
    );
    expect(prepHasFrame(alone, prepSlideKey([a])), isTrue);
    // …po spojení s dalším blokem se staré místo nepoužije.
    final joined = b.copyWith(withPrevious: true);
    final slides = prepSlides([alone, joined], PrepSlideMode.custom);
    expect(slides.single, hasLength(2));
    expect(prepHasFrame(alone, prepSlideKey(slides.single)), isFalse);
    // Klíč se uloží do přípravy.
    expect(PrepBlock.fromJson(alone.toJson())!.frameKey, '1');
  });

  test('zvýrazněná slova a záznamy kázání se uloží', () {
    const b = PrepBlock(
      id: 1,
      kind: PrepBlockKind.verse,
      passage: Passage(43, 3, 16, 16),
      marks: ['laska', 'svet'],
    );
    expect(PrepBlock.fromJson(b.toJson())!.marks, ['laska', 'svet']);
    final prep = Prep(
      id: 5,
      title: 'X',
      kind: PrepKind.sermon,
      updated: DateTime(2026),
      preached: [PrepPreached(DateTime(2026, 3, 1), 'Brno')],
    );
    final back = Prep.fromJson(jsonDecode(jsonEncode(prep.toJson())))!;
    expect(back.preached, [PrepPreached(DateTime(2026, 3, 1), 'Brno')]);
  });

  test('zvýraznění najde slovo bez ohledu na diakritiku a velikost', () {
    final spans = markedSpans('Neboť tak Bůh miloval svět', [markKey('SVĚT')]);
    expect(spans.map((s) => s.text), ['Neboť tak Bůh miloval ', 'svět']);
    expect(spans.last.style, isNotNull);
    expect(markedSpans('abc', const []).single.text, 'abc');
  });

  test('dřívější kázání nad stejným textem', () {
    expect(
      passagesOverlap(const Passage(43, 3, 0, 0), const Passage(43, 3, 16, 16)),
      isTrue,
    );
    expect(
      passagesOverlap(
        const Passage(43, 3, 1, 10),
        const Passage(43, 3, 16, 18),
      ),
      isFalse,
    );
    expect(
      passagesOverlap(const Passage(43, 3, 1, 10), const Passage(44, 3, 1, 10)),
      isFalse,
    );
    Prep make(int id, Passage p, {bool done = false}) => Prep(
      id: id,
      title: '$id',
      kind: PrepKind.sermon,
      updated: DateTime(2026),
      passages: [p],
      preached: [if (done) PrepPreached(DateTime(2025))],
    );
    final now = make(1, const Passage(43, 3, 14, 21));
    final all = [
      now,
      make(2, const Passage(43, 3, 16, 16), done: true),
      make(3, const Passage(43, 3, 16, 16)),
      make(4, const Passage(43, 4, 1, 5), done: true),
    ];
    expect(preachedOnSameText(all, now).map((p) => p.id), [2]);
  });

  test('zvýrazněné verše z deníku se sloučí do úseků', () {
    Highlight h(int ch, int v, int day) => Highlight(
      id: v,
      ref: VerseRef(43, ch, v),
      color: HighlightColor.yellow,
      createdAt: DateTime(2026, 1, day),
    );
    final list = highlightPassages([h(3, 17, 1), h(3, 16, 1), h(5, 1, 2)]);
    expect(list, [const Passage(43, 5, 1, 1), const Passage(43, 3, 16, 17)]);
  });

  test('nová příprava podle zvolené osnovy', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final funeral = prepOutlines.firstWhere((o) => o.$1 == 'Pohřeb');
    final prep = ctrl.create(title: 'Rozloučení', outline: funeral.$3);
    expect(prep.blocks.map((b) => b.text), funeral.$3.map((e) => e.$1));
    expect(prep.blocks.first.hint, funeral.$3.first.$2);
    expect(ctrl.create(template: false).blocks, isEmpty);
    // Každá osnova má body s nápovědou.
    for (final (name, about, items) in prepOutlines) {
      expect(about, isNotEmpty, reason: name);
      expect(items.length, greaterThanOrEqualTo(4), reason: name);
    }
  });

  test('hledání v přípravách bez ohledu na diakritiku', () {
    final p = Prep(
      id: 1,
      title: 'Dobrý pastýř',
      kind: PrepKind.sermon,
      updated: DateTime(2026),
      passages: const [Passage(43, 10, 11, 11)],
      blocks: const [
        PrepBlock(id: 2, kind: PrepBlockKind.note, text: 'Ovce znají hlas'),
      ],
      preached: [PrepPreached(DateTime(2026), 'Sbor Brno')],
    );
    String label(Passage x) => 'J ${x.shortLabel}';
    expect(prepMatches(p, 'pastyr', label), isTrue);
    expect(prepMatches(p, 'OVCE hlas', label), isTrue);
    expect(prepMatches(p, 'J 10', label), isTrue);
    expect(prepMatches(p, 'brno', label), isTrue);
    expect(prepMatches(p, 'vinice', label), isFalse);
    expect(prepMatches(p, '  ', label), isTrue);
  });

  test('příprava: Zpět/Znovu, psaní jako jeden krok, verze', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'A', template: false);
    expect(ctrl.canUndo(prep.id), isFalse);
    final b = ctrl.addBlock(prep.id, PrepBlockKind.note);
    // Souvislé psaní = jeden krok.
    for (final t in ['K', 'Ko', 'Kon']) {
      ctrl.updateBlock(prep.id, b.copyWith(text: t), typing: true);
    }
    ctrl.setIdea(prep.id, idea: 'Myšlenka');
    expect(ctrl.undo(prep.id), isTrue);
    expect(ctrl.byId(prep.id)!.blocks.single.text, '');
    expect(ctrl.byId(prep.id)!.idea, '');
    expect(ctrl.undo(prep.id), isTrue);
    expect(ctrl.byId(prep.id)!.blocks, isEmpty);
    expect(ctrl.canUndo(prep.id), isFalse);
    expect(ctrl.redo(prep.id), isTrue);
    expect(ctrl.redo(prep.id), isTrue);
    expect(ctrl.byId(prep.id)!.idea, 'Myšlenka');
    expect(ctrl.byId(prep.id)!.blocks.single.text, 'Kon');
    // Hlavní myšlenka se ukládá.
    final json = Prep.fromJson(ctrl.byId(prep.id)!.toJson())!;
    expect(json.idea, 'Myšlenka');
    // Verze: ručně, obnovení uloží současný stav.
    ctrl.saveVersion(prep.id, PrepVersionKind.manual);
    ctrl.setTitle(prep.id, 'B');
    final v = ctrl.versions(prep.id).first;
    expect(v.prep.title, 'A');
    ctrl.restoreVersion(v);
    expect(ctrl.byId(prep.id)!.title, 'A');
    expect(ctrl.versions(prep.id).first.kind, PrepVersionKind.beforeRestore);
    expect(ctrl.versions(prep.id).first.prep.title, 'B');
    // Smazaná příprava nemá verze.
    ctrl.remove(prep.id);
    expect(ctrl.versions(prep.id), isEmpty);
  });

  test('myšlenková mapa: uložení a Zpět', () async {
    final c = await container();
    final ctrl = c.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'A', template: false);
    expect(prep.map, isEmpty);
    ctrl.setMap(prep.id, const [
      PrepMapBranch('Texty', items: ['J 10,11'], color: 2),
      PrepMapBranch('Kroky'),
    ]);
    final back = Prep.fromJson(ctrl.byId(prep.id)!.toJson())!;
    expect(back.map.length, 2);
    expect(back.map.first.title, 'Texty');
    expect(back.map.first.items, ['J 10,11']);
    expect(back.map.first.color, 2);
    expect(back.map.last.items, isEmpty);
    expect(ctrl.undo(prep.id), isTrue);
    expect(ctrl.byId(prep.id)!.map, isEmpty);
  });
}
