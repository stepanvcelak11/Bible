import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../domain/entities/content_entities.dart';

/// Druh přípravy.
enum PrepKind {
  sermon('Kázání'),
  bibleStudy('Biblická hodina'),
  youth('Program pro mládež'),
  devotional('Zamyšlení'),
  other('Jiné');

  const PrepKind(this.label);
  final String label;
}

/// Druh bloku přípravy.
enum PrepBlockKind {
  heading('Bod'),
  note('Poznámka'),
  verse('Verš'),
  question('Otázka'),
  illustration('Ilustrace'),
  idea('Nápad');

  const PrepBlockKind(this.label);
  final String label;
}

/// Jeden blok přípravy: bod osnovy, poznámka, verš (s komentářem), otázka,
/// ilustrace nebo rychlý nápad.
@immutable
class PrepBlock {
  const PrepBlock({
    required this.id,
    required this.kind,
    this.text = '',
    this.body = '',
    this.hint = '',
    this.passage,
    this.withPrevious = false,
    this.place = PrepPlace.auto,
    this.translations = const [],
    this.parallel = false,
    this.frame,
    this.frameKey = '',
    this.step = 0,
    this.zoom = 1,
    this.marks = const [],
  });

  final int id;
  final PrepBlockKind kind;

  /// Text bloku; u verše komentář, u bodu jeho název.
  final String text;

  /// U bodu osnovy: poznámky k bodu (co v něm chci říct).
  final String body;

  /// U bodu ze šablony: nápověda, co do něj patří.
  final String hint;

  /// Biblické místo (u verše) v kanonickém číslování.
  final Passage? passage;

  /// Při kázání ukázat na stejné obrazovce jako předchozí blok.
  final bool withPrevious;

  /// Kde na obrazovce kázání blok stojí (auto = podle rozvržení).
  final PrepPlace place;

  /// U verše: překlady (id); prázdné = hlavní překlad aplikace.
  final List<String> translations;

  /// U verše s více překlady: vedle sebe (jinak pod sebou).
  final bool parallel;

  /// Ručně nastavené místo a velikost na obrazovce kázání (null =
  /// automaticky podle rozvržení).
  final PrepFrame? frame;

  /// Pro kterou obrazovku (bloky na ní) byl [frame] nastaven. Když se
  /// obrazovka změní (bloky se spojí nebo rozpojí), staré rozmístění se
  /// nepoužije a bloky se rozmístí znovu.
  final String frameKey;

  /// Na kolikáté klepnutí se blok na své obrazovce objeví (0 = hned).
  final int step;

  /// Velikost písma bloku při kázání (1 = běžná).
  final double zoom;

  /// U verše: slova zvýrazněná při kázání (porovnává se bez diakritiky
  /// a velikosti písmen).
  final List<String> marks;

  PrepBlock copyWith({
    String? text,
    String? body,
    PrepBlockKind? kind,
    bool? withPrevious,
    PrepPlace? place,
    List<String>? translations,
    bool? parallel,
    PrepFrame? Function()? frame,
    String? frameKey,
    int? step,
    double? zoom,
    List<String>? marks,
  }) => PrepBlock(
    id: id,
    kind: kind ?? this.kind,
    text: text ?? this.text,
    body: body ?? this.body,
    hint: hint,
    passage: passage,
    withPrevious: withPrevious ?? this.withPrevious,
    place: place ?? this.place,
    translations: translations ?? this.translations,
    parallel: parallel ?? this.parallel,
    frame: frame == null ? this.frame : frame(),
    frameKey: frameKey ?? this.frameKey,
    step: step ?? this.step,
    zoom: zoom ?? this.zoom,
    marks: marks ?? this.marks,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    if (text.isNotEmpty) 'text': text,
    if (body.isNotEmpty) 'body': body,
    if (hint.isNotEmpty) 'hint': hint,
    if (passage case final p?)
      'ref': [p.bookId, p.chapter, p.verse, p.end, p.endChapter],
    if (withPrevious) 'join': true,
    if (place != PrepPlace.auto) 'place': place.name,
    if (translations.isNotEmpty) 'tr': translations,
    if (parallel) 'par': true,
    if (frame case final f?) 'frame': f.toJson(),
    if (frame != null && frameKey.isNotEmpty) 'fk': frameKey,
    if (step != 0) 'step': step,
    if (zoom != 1) 'zoom': zoom,
    if (marks.isNotEmpty) 'mk': marks,
  };

  static PrepBlock? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final kind = PrepBlockKind.values.asNameMap()[json['kind']];
    if (id is! int || kind == null) return null;
    final text = json['text'];
    final body = json['body'];
    final hint = json['hint'];
    final ref = json['ref'];
    Passage? passage;
    if (ref is List && ref.length >= 4 && ref.every((e) => e is int)) {
      passage = Passage.fromJson(ref);
    }
    if (kind == PrepBlockKind.verse && passage == null) return null;
    return PrepBlock(
      id: id,
      kind: kind,
      text: text is String ? text : '',
      body: body is String ? body : '',
      hint: hint is String ? hint : '',
      passage: passage,
      withPrevious: json['join'] == true,
      place: PrepPlace.values.asNameMap()[json['place']] ?? PrepPlace.auto,
      translations: [
        if (json['tr'] case final List<Object?> l)
          for (final t in l)
            if (t is String) t,
      ],
      parallel: json['par'] == true,
      frame: PrepFrame.fromJson(json['frame']),
      frameKey: json['fk'] is String ? json['fk']! as String : '',
      step: switch (json['step']) {
        final int n when n >= 0 => n,
        _ => 0,
      },
      zoom: switch (json['zoom']) {
        final num z => z.toDouble().clamp(0.4, 3.0),
        _ => 1.0,
      },
      marks: [
        if (json['mk'] case final List<Object?> l)
          for (final m in l)
            if (m is String && m.isNotEmpty) m,
      ],
    );
  }
}

Passage? _passage(Object? ref) =>
    ref is List && ref.length >= 4 && ref.every((e) => e is int)
    ? Passage.fromJson(ref)
    : null;

/// Příprava kázání, biblické hodiny nebo programu.
@immutable
class Prep {
  const Prep({
    required this.id,
    required this.title,
    required this.kind,
    required this.updated,
    this.date,
    this.passages = const [],
    this.blocks = const [],
    this.preached = const [],
    this.series = '',
    this.scratch = '',
    this.idea = '',
    this.aim = '',
    this.map = const [],
  });

  /// Čas vytvoření v ms – zároveň jedinečný identifikátor.
  final int id;
  final String title;
  final PrepKind kind;
  final DateTime updated;

  /// Kdy se bude kázat / konat.
  final DateTime? date;

  /// Hlavní biblické texty (kanonické číslování).
  final List<Passage> passages;
  final List<PrepBlock> blocks;

  /// Kdy a kde se podle přípravy už kázalo (od nejstaršího).
  final List<PrepPreached> preached;

  /// Série kázání, do které příprava patří (prázdné = žádná).
  final String series;

  /// Zápisník: volné myšlenky k přípravě (přepisují se, pak se přenesou
  /// do bloků).
  final String scratch;

  /// Hlavní myšlenka jednou větou.
  final String idea;

  /// Co si mají posluchači odnést / udělat.
  final String aim;

  /// Myšlenková mapa: větve kolem hlavní myšlenky ([idea]).
  final List<PrepMapBranch> map;

  /// První hlavní text.
  Passage? get passage => passages.firstOrNull;

  Prep copyWith({
    String? title,
    PrepKind? kind,
    DateTime? Function()? date,
    List<Passage>? passages,
    List<PrepBlock>? blocks,
    List<PrepPreached>? preached,
    String? series,
    String? scratch,
    String? idea,
    String? aim,
    List<PrepMapBranch>? map,
  }) => Prep(
    id: id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    updated: DateTime.now(),
    date: date == null ? this.date : date(),
    passages: passages ?? this.passages,
    blocks: blocks ?? this.blocks,
    preached: preached ?? this.preached,
    series: series ?? this.series,
    scratch: scratch ?? this.scratch,
    idea: idea ?? this.idea,
    aim: aim ?? this.aim,
    map: map ?? this.map,
  );

  /// Počet slov (poznámky, body, otázky…) – pro odhad délky.
  int get words => blocks.fold(
    title.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length,
    (n, b) =>
        n +
        '${b.text} ${b.body}'
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .length,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'updated': updated.millisecondsSinceEpoch,
    if (date != null) 'date': date!.millisecondsSinceEpoch,
    if (passages.isNotEmpty)
      'refs': [
        for (final p in passages)
          [p.bookId, p.chapter, p.verse, p.end, p.endChapter],
      ],
    'blocks': [for (final b in blocks) b.toJson()],
    if (preached.isNotEmpty) 'done': [for (final d in preached) d.toJson()],
    if (series.isNotEmpty) 'series': series,
    if (scratch.isNotEmpty) 'scratch': scratch,
    if (idea.isNotEmpty) 'idea': idea,
    if (aim.isNotEmpty) 'aim': aim,
    if (map.isNotEmpty) 'map': [for (final b in map) b.toJson()],
  };

  static Prep? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final title = json['title'];
    if (id is! int || title is! String) return null;
    final updated = json['updated'];
    final date = json['date'];
    final refs = json['refs'];
    final blocks = json['blocks'];
    return Prep(
      id: id,
      title: title,
      kind: PrepKind.values.asNameMap()[json['kind']] ?? PrepKind.other,
      updated: DateTime.fromMillisecondsSinceEpoch(
        updated is int ? updated : id,
      ),
      date: date is int ? DateTime.fromMillisecondsSinceEpoch(date) : null,
      passages: [
        // Starší zálohy: jeden hlavní text v 'ref'.
        if (refs is List)
          for (final r in refs) ?_passage(r)
        else
          ?_passage(json['ref']),
      ],
      blocks: [
        if (blocks is List)
          for (final b in blocks) ?PrepBlock.fromJson(b),
      ],
      preached: [
        if (json['done'] case final List<Object?> l)
          for (final d in l) ?PrepPreached.fromJson(d),
      ]..sort((a, b) => a.date.compareTo(b.date)),
      series: switch (json['series']) {
        final String s => s.trim(),
        _ => '',
      },
      scratch: switch (json['scratch']) {
        final String s => s,
        _ => '',
      },
      idea: switch (json['idea']) {
        final String s => s,
        _ => '',
      },
      aim: switch (json['aim']) {
        final String s => s,
        _ => '',
      },
      map: [
        if (json['map'] case final List<Object?> l)
          for (final b in l) ?PrepMapBranch.fromJson(b),
      ],
    );
  }
}

/// Větev myšlenkové mapy: nadpis (Téma, Texty, Aplikace…) a myšlenky.
@immutable
class PrepMapBranch {
  const PrepMapBranch(this.title, {this.items = const [], this.color = 0});

  final String title;
  final List<String> items;

  /// Index barvy větve.
  final int color;

  PrepMapBranch copyWith({String? title, List<String>? items, int? color}) =>
      PrepMapBranch(
        title ?? this.title,
        items: items ?? this.items,
        color: color ?? this.color,
      );

  Map<String, Object?> toJson() => {
    't': title,
    if (items.isNotEmpty) 'i': items,
    if (color != 0) 'c': color,
  };

  static PrepMapBranch? fromJson(Object? json) {
    if (json is! Map || json['t'] is! String) return null;
    return PrepMapBranch(
      json['t'] as String,
      items: [
        if (json['i'] case final List<Object?> l)
          for (final i in l)
            if (i is String) i,
      ],
      color: json['c'] is int ? json['c'] as int : 0,
    );
  }
}

/// Výchozí větve myšlenkové mapy (nadpis, nápověda co do ní patří).
const prepMapDefaults = [
  ('Téma', 'O čem to je? Klíčová slova.'),
  ('Texty', 'Biblická místa – např. J 10,11 nebo Ž 23.'),
  ('Co text říká', 'Kdo, co, komu, proč? Co se tam děje?'),
  ('Co si odnést', 'Jedna věc, kterou si mají zapamatovat.'),
  ('Aplikace v životě', 'Kde se to dotkne všedního dne?'),
  ('Kroky', 'Konkrétní kroky na tento týden.'),
  ('Příběhy a obrazy', 'Ilustrace, přirovnání, zážitky.'),
  ('Otázky', 'Co lidi napadne? Na co odpovědět?'),
];

/// Nápověda k větvi (u výchozích nadpisů), jinak prázdná.
String prepMapHint(String title) =>
    prepMapDefaults.where((d) => d.$1 == title).firstOrNull?.$2 ?? '';

/// Záznam, že se podle přípravy kázalo: kdy a kde (sbor, místo).
@immutable
class PrepPreached {
  const PrepPreached(this.date, [this.place = '']);

  final DateTime date;
  final String place;

  List<Object> toJson() => [date.millisecondsSinceEpoch, place];

  static PrepPreached? fromJson(Object? json) => switch (json) {
    [final int ms, final String place] => PrepPreached(
      DateTime.fromMillisecondsSinceEpoch(ms),
      place,
    ),
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is PrepPreached && other.date == date && other.place == place;

  @override
  int get hashCode => Object.hash(date, place);
}

/// Jestli se dvě místa překrývají (stejná kniha a společné verše).
bool passagesOverlap(Passage a, Passage b) {
  if (a.bookId != b.bookId) return false;
  int key(int c, int v) => c * 1000 + v;
  final a0 = key(a.chapter, a.wholeChapter ? 0 : a.verse);
  final a1 = key(a.endChapter, a.wholeChapter ? 999 : a.end);
  final b0 = key(b.chapter, b.wholeChapter ? 0 : b.verse);
  final b1 = key(b.endChapter, b.wholeChapter ? 999 : b.end);
  return a0 <= b1 && b0 <= a1;
}

/// Dřívější kázání nad stejným textem (překrývající se hlavní text), která
/// se už kázala – aby se kazatel neopakoval.
List<Prep> preachedOnSameText(List<Prep> all, Prep prep) => [
  for (final other in all)
    if (other.id != prep.id &&
        other.preached.isNotEmpty &&
        other.passages.any(
          (a) => prep.passages.any((b) => passagesOverlap(a, b)),
        ))
      other,
];

/// Jiné přípravy, ve kterých se místo [p] objevuje (hlavní text nebo
/// blok verše), s tím, co jste k němu tehdy napsali (komentář bloku).
/// Nejdřív odkázané, pak nejnovější.
List<(Prep, String)> passageUses(List<Prep> all, int selfId, Passage p) {
  final out = <(Prep, String)>[];
  for (final other in all) {
    if (other.id == selfId) continue;
    final block = other.blocks
        .where((b) => b.passage != null && passagesOverlap(b.passage!, p))
        .firstOrNull;
    if (block == null && !other.passages.any((x) => passagesOverlap(x, p))) {
      continue;
    }
    out.add((other, block?.text.trim() ?? ''));
  }
  DateTime when(Prep x) => x.preached.lastOrNull?.date ?? x.date ?? x.updated;
  return out..sort((a, b) {
    final done = (b.$1.preached.isNotEmpty ? 1 : 0).compareTo(
      a.$1.preached.isNotEmpty ? 1 : 0,
    );
    return done != 0 ? done : when(b.$1).compareTo(when(a.$1));
  });
}

/// Názvy sérií (od naposledy upravené).
List<String> prepSeriesNames(List<Prep> all) => [
  ...{
    for (final p in [...all]..sort((a, b) => b.updated.compareTo(a.updated)))
      if (p.series.isNotEmpty) p.series,
  },
];

/// Přípravy série v pořadí kázání: podle data, bez data na konci
/// (v pořadí založení).
List<Prep> seriesPreps(List<Prep> all, String series) =>
    [
      for (final p in all)
        if (p.series == series) p,
    ]..sort((a, b) {
      if (a.date != null && b.date != null) return a.date!.compareTo(b.date!);
      if (a.date != null) return -1;
      if (b.date != null) return 1;
      return a.id.compareTo(b.id);
    });

/// Navržený text pro další kázání série: kapitola po té, kde série
/// zatím skončila (v knize posledního textu). [chapters] = počet kapitol
/// knihy; null, když kniha skončila.
Passage? nextSeriesPassage(List<Prep> preps, int Function(int book) chapters) {
  final last = preps.reversed.expand((p) => p.passages.reversed).firstOrNull;
  if (last == null) return null;
  final next = last.endChapter + 1;
  if (next > chapters(last.bookId)) return null;
  return Passage(last.bookId, next, 0, 0);
}

/// Ručně nastavený obdélník bloku na obrazovce kázání (zlomky šířky
/// a výšky plochy, 0–1).
@immutable
class PrepFrame {
  const PrepFrame(this.x, this.y, this.w, this.h);

  final double x, y, w, h;

  /// Posune / změní velikost, ale nechá rámeček celý na ploše.
  PrepFrame moved(double dx, double dy) =>
      PrepFrame((x + dx).clamp(0, 1 - w), (y + dy).clamp(0, 1 - h), w, h);

  PrepFrame resized(double dw, double dh) =>
      PrepFrame(x, y, (w + dw).clamp(0.12, 1 - x), (h + dh).clamp(0.08, 1 - y));

  List<double> toJson() => [
    for (final v in [x, y, w, h]) (v * 1000).roundToDouble() / 1000,
  ];

  static PrepFrame? fromJson(Object? json) {
    if (json is! List || json.length != 4 || json.any((v) => v is! num)) {
      return null;
    }
    final [x, y, w, h] = [for (final v in json) (v as num).toDouble()];
    if (w <= 0 || h <= 0) return null;
    return PrepFrame(x, y, w, h).moved(0, 0);
  }

  @override
  bool operator ==(Object other) =>
      other is PrepFrame &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h;

  @override
  int get hashCode => Object.hash(x, y, w, h);
}

/// Místo bloku na obrazovce kázání.
enum PrepPlace {
  auto('Podle rozvržení'),
  full('Přes celou šířku'),
  left('Vlevo'),
  right('Vpravo');

  const PrepPlace(this.label);
  final String label;
}

/// Rozvržení obrazovky kázání pro bloky bez vlastního místa.
enum PrepLayout {
  stacked('Vše pod sebou'),
  versesLeft('Bible vlevo, poznámky vpravo'),
  versesRight('Poznámky vlevo, Bible vpravo');

  const PrepLayout(this.label);
  final String label;
}

/// Kde blok při daném rozvržení stojí (body osnovy přes celou šířku).
PrepPlace prepPlaceOf(PrepBlock b, PrepLayout layout) {
  if (b.place != PrepPlace.auto) return b.place;
  if (b.kind == PrepBlockKind.heading) return PrepPlace.full;
  final verse = b.passage != null;
  return switch (layout) {
    PrepLayout.stacked => PrepPlace.full,
    PrepLayout.versesLeft => verse ? PrepPlace.left : PrepPlace.right,
    PrepLayout.versesRight => verse ? PrepPlace.right : PrepPlace.left,
  };
}

/// Řádek obrazovky kázání: buď jeden blok přes celou šířku, nebo dva
/// sloupce (levý a pravý). Sloupec bez bloků se nevytváří – pak je
/// řádek přes celou šířku.
typedef PrepRow = ({List<PrepBlock> left, List<PrepBlock> right});

List<PrepRow> prepRows(List<PrepBlock> blocks, PrepLayout layout) {
  final rows = <PrepRow>[];
  PrepRow? open;
  for (final b in blocks) {
    final place = prepPlaceOf(b, layout);
    if (place == PrepPlace.full) {
      open = null;
      rows.add((left: [b], right: const []));
      continue;
    }
    if (open == null) {
      open = (left: <PrepBlock>[], right: <PrepBlock>[]);
      rows.add(open);
    }
    (place == PrepPlace.left ? open.left : open.right).add(b);
  }
  return rows;
}

/// Jak při kázání rozdělit bloky na obrazovky.
enum PrepSlideMode {
  /// Podle nastavení „spolu s předchozím“ u jednotlivých bloků.
  custom,

  /// Dřívější volba „po jednom“ – dnes stejné jako [custom] (spojené
  /// bloky zůstávají vždy spolu).
  single,

  /// Bod osnovy se vším, co pod ním je.
  sections,
}

/// Rozdělí bloky na obrazovky (každá obrazovka = jeden nebo víc bloků).
List<List<PrepBlock>> prepSlides(List<PrepBlock> blocks, PrepSlideMode mode) {
  final out = <List<PrepBlock>>[];
  for (final b in blocks) {
    final join =
        out.isNotEmpty &&
        // Bloky spojené řetízkem jsou spolu vždy.
        (b.withPrevious ||
            (mode == PrepSlideMode.sections &&
                b.kind != PrepBlockKind.heading &&
                out.last.first.kind == PrepBlockKind.heading));
    join ? out.last.add(b) : out.add([b]);
  }
  return out;
}

/// Klíč obrazovky (které bloky na ní jsou) pro [PrepBlock.frameKey].
String prepSlideKey(List<PrepBlock> slide) => slide.map((b) => b.id).join(',');

/// Má blok ruční rozmístění právě pro tuto obrazovku?
bool prepHasFrame(PrepBlock b, String slideKey) =>
    b.frame != null && b.frameKey == slideKey;

/// Šablony osnov: body (název, nápověda co do bodu patří).
const prepTemplates = <PrepKind, List<(String, String)>>{
  PrepKind.sermon: [
    ('Úvod', 'Čím zaujmout? O čem to dnes bude?'),
    ('1. bod', 'Co text říká? Hlavní myšlenka, verš, vysvětlení.'),
    ('2. bod', 'Další krok myšlenky, příklad, souvislost.'),
    ('3. bod', 'Vyvrcholení, kam to celé míří.'),
    ('Aplikace', 'Co s tím v pondělí? Konkrétní krok pro posluchače.'),
    ('Závěr a modlitba', 'Shrnutí jednou větou, výzva, modlitba.'),
  ],
  PrepKind.bibleStudy: [
    ('Úvod a modlitba', 'Otázka na rozehřátí, modlitba.'),
    ('Čtení textu', 'Kdo čte, v jakém překladu, kontext.'),
    ('Pozorování', 'Co text říká? Kdo, co, kde, kdy?'),
    ('Výklad', 'Co to znamenalo tehdy a co znamená dnes?'),
    ('Otázky do diskuze', 'Otázky, které otevřou rozhovor.'),
    ('Aplikace a modlitba', 'Co si odnést, za co se modlit.'),
  ],
  PrepKind.youth: [
    ('Rozehřátí', 'Hra nebo otázka, která uvede téma.'),
    ('Příběh / text', 'Jak text podat živě?'),
    ('Hlavní myšlenka', 'Jedna věta, kterou si mají zapamatovat.'),
    ('Diskuze ve skupinkách', 'Otázky pro skupinky.'),
    ('Aktivita', 'Co budeme dělat, co je potřeba připravit.'),
    ('Modlitba', 'Jak zakončit.'),
  ],
  PrepKind.devotional: [
    ('Text', 'Proč právě tento text?'),
    ('Myšlenka', 'Co mě v textu oslovilo?'),
    ('Pro život', 'Co to znamená pro nás dnes?'),
    ('Modlitba', 'Krátká modlitba.'),
  ],
  PrepKind.other: [],
};

/// Další osnovy pro pomocníka přípravy – různé způsoby, jak kázání
/// nebo program postavit: (název, krátký popis, body s nápovědou).
const prepOutlines = <(String, String, List<(String, String)>)>[
  (
    'Od textu ke kázání',
    'Postup podle série Jiřího Bukovského: nejdřív porozumět textu tak, '
        'jak byl myšlen, a teprve pak stavět poselství pro dnešek. Žádný '
        'vlastní nápad „naroubovaný“ na verš. Den 1 čtení, den 2 '
        'souvislosti, den 3 struktura a hlavní věta, den 4 kázání.',
    [
      (
        'Pozorné čtení a otázky',
        'Den 1 · Přečti pasáž 3× nahlas. Zapiš, co překvapuje, zaráží nebo '
            'nedává hned smysl – to bývají nejlepší háčky pro kázání.',
      ),
      (
        'Srovnání překladů',
        'Den 1 · Vedle sebe 2–3 překlady. Kde se liší, bývá zajímavý '
            'významový odstín, který jde posluchačům jednoduše vysvětlit.',
      ),
      (
        'Žánr a hranice textu',
        'Den 2 · Kde myšlenkový celek začíná a končí (ne podle čísel '
            'kapitol)? Podobenství má jednu pointu, dopis je argumentace '
            '(sleduj logiku), vyprávění pracuje s napětím a postavami.',
      ),
      (
        'Literární kontext',
        'Den 2 · Co předchází a co následuje? Jednou větou: jaký problém '
            'svých čtenářů autor touto pasáží řeší?',
      ),
      (
        'Dobový kontext',
        'Den 2 · Jen reálie, které mění význam, ne zajímavosti pro efekt '
            '(např. kdo byli celníci a farizeové v L 15).',
      ),
      (
        'Křížové odkazy',
        'Den 2 · Na jaký starší obraz text navazuje (např. pastýř ve '
            'Starém zákoně)? Bible jako jeden velký příběh.',
      ),
      (
        'Struktura textu',
        'Den 3 · Rozkresli kostru: začátek – obrat – těžiště – závěr. Ta '
            'určí i osnovu kázání; vrchol textu = vrchol kázání.',
      ),
      (
        'Jedna hlavní věta',
        'Den 3 · Co chtěl autor říct tehdy? Co to znamená pro nás dnes '
            '(stejný princip, dnešní situace)?',
      ),
      (
        'Úvod, dnešní paralely a aplikace',
        'Den 4 · Teprve teď úvod, ilustrace, aplikace a závěr.',
      ),
    ],
  ),
  (
    'Zkoumání textu za 15 minut',
    'Rychlý postup na libovolnou pasáž – čtení, žánr, souvislosti a '
        'hlavní pointa.',
    [
      (
        '2 min · Čtení v překladech',
        'Přečti úsek dvakrát ve 2–3 překladech. Kde se liší?',
      ),
      (
        '3 min · Žánr a okolí',
        'Jaký je to žánr? Projdi okolní odstavce – co předchází a následuje.',
      ),
      (
        '5 min · Reálie a křížové odkazy',
        'Ověř dobové reálie, které mění význam, a křížové odkazy.',
      ),
      (
        '5 min · Struktura a pointa',
        'Rozkresli stavbu textu a napiš jednu větu o hlavní pointě.',
      ),
    ],
  ),
  (
    'Výkladové kázání',
    'Text krok za krokem – kázání vychází z jednoho úseku.',
    [
      ('Úvod', 'Proč tento text? Otázka nebo situace, která do něj vede.'),
      ('Souvislosti', 'Kdo, komu a proč píše; co předchází a co následuje.'),
      ('Výklad 1. části', 'Co text říká a co znamenal pro první čtenáře.'),
      ('Výklad 2. části', 'Další úsek – klíčová slova, obraz, napětí.'),
      ('Hlavní myšlenka', 'Jedna věta, kterou text chce říct dnes.'),
      ('Aplikace a závěr', 'Co to znamená v pondělí? Výzva a modlitba.'),
    ],
  ),
  (
    'Problém – řešení',
    'Od otázky, se kterou lidé zápasí, k odpovědi evangelia.',
    [
      ('Problém', 'S čím lidé zápasí? Konkrétní příběh nebo zkušenost.'),
      ('Proč to bolí', 'Co je pod povrchem – strach, vina, osamělost…'),
      ('Co říká Bible', 'Text, který na problém odpovídá.'),
      ('Kristus jako odpověď', 'Co Bůh udělal a dělá v Ježíši.'),
      ('Krok pro tento týden', 'Jedna konkrétní věc, kterou lze udělat.'),
    ],
  ),
  (
    'Příběhové kázání',
    'Kázání vystavěné jako příběh: napětí, zvrat, rozuzlení.',
    [
      ('Vstup do příběhu', 'Scéna, postavy, situace – ať posluchači vidí.'),
      ('Napětí', 'Kde to drhne? Co je v sázce?'),
      ('Zvrat', 'Kde do příběhu vstoupí Bůh nebo nečekaná pravda.'),
      ('Rozuzlení', 'Jak příběh končí a co to odhaluje o Bohu.'),
      ('Náš příběh', 'Kde jsme v tom příběhu my dnes?'),
    ],
  ),
  (
    'Tematické kázání',
    'Jedno téma pohledem celé Bible.',
    [
      ('Téma a otázka', 'Proč o tom mluvit právě teď?'),
      ('Starý zákon', 'Kde se téma objevuje poprvé, jak se rozvíjí.'),
      ('Ježíš', 'Co o tom Ježíš říká a jak to žije.'),
      ('Apoštolové a církev', 'Jak to rozvíjejí listy Nového zákona.'),
      ('Námitky a otázky', 'Co lidi napadne, s čím zápasí.'),
      ('Aplikace', 'Co z toho plyne pro život jednotlivce i sboru.'),
    ],
  ),
  (
    'Pohřeb',
    'Útěcha, vzpomínka a naděje vzkříšení.',
    [
      ('Přivítání a útěcha', 'Slova pro pozůstalé, Boží blízkost v zármutku.'),
      ('Vzpomínka', 'Život zesnulého – co dal druhým, čím byl.'),
      ('Biblický text', 'Např. J 11,25–26, Ž 23, 1Te 4,13–14.'),
      ('Naděje', 'Kristovo vzkříšení – smrt nemá poslední slovo.'),
      ('Modlitba a požehnání', 'Za pozůstalé, poděkování za život.'),
    ],
  ),
  (
    'Svatba',
    'Radost, smlouva a Boží požehnání pro manžele.',
    [
      ('Přivítání', 'Radost ze dne, kdo se schází a proč.'),
      ('Biblický text', 'Např. 1K 13, Kaz 4,9–12, Ef 5,25–33.'),
      ('Láska podle Bible', 'Láska jako rozhodnutí, věrnost a služba.'),
      ('Slovo snoubencům', 'Osobní slovo – co jim přát, na co pamatovat.'),
      ('Požehnání', 'Modlitba za manžele a jejich domov.'),
    ],
  ),
  (
    'Rodinná bohoslužba',
    'Pro děti i dospělé společně – krátce a názorně.',
    [
      ('Otázka nebo předmět', 'Něco, co děti uvidí nebo vezmou do ruky.'),
      ('Příběh z Bible', 'Vyprávět živě, ne číst dlouhý text.'),
      ('Co to znamená', 'Jedna myšlenka srozumitelná dětem.'),
      ('Zapojení', 'Písnička, gesto, krátká hra nebo úkol.'),
      ('Modlitba', 'Krátká, aby se mohly přidat i děti.'),
    ],
  ),
];

/// Přípravy (uložené v nastavení zařízení, součást zálohy).
class PrepController extends Notifier<List<Prep>> {
  Timer? _saveTimer;

  /// Změny při psaní, které se ještě nepromítly do [state] (viz [_set]).
  List<Prep>? _pending;

  @override
  List<Prep> build() {
    ref.onDispose(() {
      _saveTimer?.cancel();
      // Nic z rozepsaného se neztratí.
      if (_pending case final p?) _save(p);
    });
    final list = <Prep>[];
    for (final s in ref.read(appPreferencesProvider).preps) {
      try {
        final p = Prep.fromJson(jsonDecode(s));
        if (p != null) list.add(p);
      } on FormatException {
        // Poškozená položka se přeskočí.
      }
    }
    return list..sort((a, b) => b.updated.compareTo(a.updated));
  }

  /// Aktuální seznam včetně změn, které čekají na promítnutí.
  List<Prep> get _list => _pending ?? state;

  /// Promítne čekající změny z psaní hned (a uloží je).
  void _flush() {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    _saveTimer?.cancel();
    state = pending;
    _save(pending);
  }

  void _save(List<Prep> list) => ref.read(appPreferencesProvider).setPreps([
    for (final p in list) jsonEncode(p.toJson()),
  ]);

  /// [debounce] = časté drobné změny (posouvání rámečku…): ukáží se
  /// hned, uloží se po chvíli.
  ///
  /// [typing] = psaní textu: do [state] se změna promítne až po krátké
  /// pauze. Jinak by se s každým písmenem znovu sestavil celý editor,
  /// seznam příprav i vše, co přípravy sleduje – u delší přípravy (celé
  /// kapitoly, desítky bloků) se pak psaní zadrhávalo. Text je mezitím
  /// v textovém poli; ostatní akce pracují s čekající verzí ([_list]).
  void _set(List<Prep> list, {bool debounce = false, bool typing = false}) {
    _saveTimer?.cancel();
    if (typing) {
      _pending = list;
      _saveTimer = Timer(const Duration(milliseconds: 350), _flush);
      return;
    }
    _pending = null;
    state = list;
    debounce
        ? _saveTimer = Timer(
            const Duration(milliseconds: 500),
            () => _save(state),
          )
        : _save(list);
  }

  int _newId(Iterable<int> taken) {
    var id = DateTime.now().millisecondsSinceEpoch;
    while (taken.contains(id)) {
      id++;
    }
    return id;
  }

  Prep? byId(int id) => _list.where((p) => p.id == id).firstOrNull;

  /// Nová příprava; s šablonou osnovy podle druhu.
  Prep create({
    String title = '',
    PrepKind kind = PrepKind.sermon,
    List<Passage> passages = const [],
    bool template = true,
    List<(String, String)>? outline,
  }) {
    final id = _newId(_list.map((p) => p.id));
    var blockId = id;
    final prep = Prep(
      id: id,
      title: title,
      kind: kind,
      updated: DateTime.now(),
      passages: passages,
      blocks: [
        for (final p in passages)
          PrepBlock(id: blockId++, kind: PrepBlockKind.verse, passage: p),
        if (template)
          for (final (t, hint) in outline ?? prepTemplates[kind]!)
            PrepBlock(
              id: blockId++,
              kind: PrepBlockKind.heading,
              text: t,
              hint: hint,
            ),
      ],
    );
    _set([prep, ..._list]);
    return prep;
  }

  void update(
    Prep prep, {
    bool debounce = false,
    bool typing = false,
    bool record = true,
    bool? burst,
  }) {
    // Úprava sestavená ze starší verze (widget ještě nedostal rozepsaný
    // text) nesmí rozepsaný text přepsat.
    if (!typing && _pending != null) prep = _rebase(prep);
    if (byId(prep.id) case final old?) {
      if (record) _remember(old, burst: burst ?? typing);
      _autoVersion(old);
    }
    _set(
      [
        prep,
        for (final p in _list)
          if (p.id != prep.id) p,
      ],
      debounce: debounce,
      typing: typing,
    );
  }

  // --- Zpět / Znovu -----------------------------------------------------------

  final _history = <int, _PrepHistory>{};

  /// Mění se, když přibude nebo ubude krok Zpět / Znovu.
  final historyChanges = ValueNotifier<int>(0);

  /// Uloží stav před změnou pro Zpět. Souvislé psaní (a drobné posuny)
  /// tvoří jeden krok.
  void _remember(Prep old, {required bool burst}) {
    final h = _history.putIfAbsent(old.id, _PrepHistory.new);
    final now = DateTime.now();
    final last = h.lastBurst;
    h.lastBurst = burst ? now : null;
    if (burst &&
        last != null &&
        now.difference(last) < const Duration(milliseconds: 1500)) {
      return;
    }
    h.undo.add(old);
    if (h.undo.length > 100) h.undo.removeAt(0);
    h.redo.clear();
    historyChanges.value++;
  }

  bool canUndo(int prepId) => _history[prepId]?.undo.isNotEmpty ?? false;
  bool canRedo(int prepId) => _history[prepId]?.redo.isNotEmpty ?? false;

  /// Vrátí poslední změnu přípravy.
  bool undo(int prepId) => _step(prepId, redo: false);

  /// Znovu provede vrácenou změnu.
  bool redo(int prepId) => _step(prepId, redo: true);

  bool _step(int prepId, {required bool redo}) {
    _flush();
    final h = _history[prepId];
    final from = redo ? h?.redo : h?.undo;
    final current = byId(prepId);
    if (h == null || from == null || from.isEmpty || current == null) {
      return false;
    }
    (redo ? h.undo : h.redo).add(current);
    h.lastBurst = null;
    final target = from.removeLast().copyWith();
    _set([for (final p in _list) p.id == prepId ? target : p]);
    historyChanges.value++;
    return true;
  }

  // --- Verze ------------------------------------------------------------------

  /// Uložené verze příprav (id přípravy → od nejstarší).
  late final Map<int, List<PrepVersion>> _versions = _loadVersions();

  Map<int, List<PrepVersion>> _loadVersions() {
    final raw = ref.read(appPreferencesProvider).prepVersions;
    final out = <int, List<PrepVersion>>{};
    if (raw == null) return out;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return out;
      for (final MapEntry(:key, :value) in json.entries) {
        final id = int.tryParse('$key');
        if (id == null || value is! List) continue;
        out[id] = [for (final v in value) ?PrepVersion.fromJson(v)];
      }
    } on FormatException {
      // Poškozené verze se zahodí.
    }
    return out;
  }

  void _saveVersions() => ref
      .read(appPreferencesProvider)
      .setPrepVersions(
        jsonEncode({
          for (final MapEntry(:key, :value) in _versions.entries)
            if (value.isNotEmpty) '$key': [for (final v in value) v.toJson()],
        }),
      );

  /// Uložené verze přípravy, od nejnovější.
  List<PrepVersion> versions(int prepId) =>
      (_versions[prepId] ?? const <PrepVersion>[]).reversed.toList();

  static const maxVersions = 30;

  /// Uloží verzi přípravy (ručně, před kázáním, před obnovením…).
  void saveVersion(int prepId, PrepVersionKind kind) {
    _flush();
    final prep = byId(prepId);
    if (prep != null) _addVersion(prep, kind);
  }

  void _addVersion(Prep prep, PrepVersionKind kind) {
    final list = _versions.putIfAbsent(prep.id, () => []);
    final json = jsonEncode(prep.toJson()..remove('updated'));
    if (list.isNotEmpty &&
        jsonEncode(list.last.prep.toJson()..remove('updated')) == json) {
      // Nic se nezměnilo – jen přejmenovat na důležitější druh.
      if (kind != PrepVersionKind.auto) {
        list.last = PrepVersion(DateTime.now(), kind, list.last.prep);
        _saveVersions();
      }
      return;
    }
    list.add(PrepVersion(DateTime.now(), kind, prep));
    if (list.length > maxVersions) list.removeAt(0);
    _saveVersions();
  }

  /// Jednou denně se uloží stav přípravy před první změnou toho dne.
  void _autoVersion(Prep old) {
    final last = _versions[old.id]?.lastOrNull?.time;
    final now = DateTime.now();
    if (last != null &&
        last.year == now.year &&
        last.month == now.month &&
        last.day == now.day) {
      return;
    }
    if (old.blocks.every((b) => b.text.isEmpty && b.body.isEmpty) &&
        old.title.isEmpty) {
      return;
    }
    _addVersion(old, PrepVersionKind.auto);
  }

  /// Vrátí přípravu do uložené verze (současný stav se uloží jako verze
  /// a jde vrátit i tlačítkem Zpět).
  void restoreVersion(PrepVersion version) {
    // Rozepsaný text se nejdřív uloží, jinak by ho obnovení převzalo.
    _flush();
    final current = byId(version.prep.id);
    if (current == null) return;
    _addVersion(current, PrepVersionKind.beforeRestore);
    update(
      version.prep.copyWith(preached: current.preached, series: current.series),
    );
  }

  void deleteVersion(PrepVersion version) {
    _versions[version.prep.id]?.remove(version);
    _saveVersions();
  }

  /// Doplní do [prep] rozepsaný text (z [_pending]), který [prep] nemění.
  Prep _rebase(Prep prep) {
    final committed = state.where((p) => p.id == prep.id).firstOrNull;
    final latest = _list.where((p) => p.id == prep.id).firstOrNull;
    if (committed == null || latest == null || identical(committed, latest)) {
      return prep;
    }
    final was = {for (final b in committed.blocks) b.id: b};
    final now = {for (final b in latest.blocks) b.id: b};
    PrepBlock block(PrepBlock b) {
      final (w, n) = (was[b.id], now[b.id]);
      if (w == null || n == null) return b;
      return b.copyWith(
        text: b.text == w.text ? n.text : b.text,
        body: b.body == w.body ? n.body : b.body,
      );
    }

    return prep.copyWith(
      title: prep.title == committed.title ? latest.title : prep.title,
      scratch: prep.scratch == committed.scratch
          ? latest.scratch
          : prep.scratch,
      idea: prep.idea == committed.idea ? latest.idea : prep.idea,
      aim: prep.aim == committed.aim ? latest.aim : prep.aim,
      blocks: [for (final b in prep.blocks) block(b)],
    );
  }

  /// Zařadí přípravu do série (prázdné = vyřadit).
  void setSeries(int prepId, String series) {
    final prep = byId(prepId);
    if (prep != null) update(prep.copyWith(series: series.trim()));
  }

  /// Zápisník přípravy při psaní.
  void setScratch(int prepId, String text) {
    final prep = byId(prepId);
    if (prep != null) update(prep.copyWith(scratch: text), typing: true);
  }

  /// Hlavní myšlenka a cíl při psaní.
  void setIdea(int prepId, {String? idea, String? aim}) {
    final prep = byId(prepId);
    if (prep != null) {
      update(prep.copyWith(idea: idea, aim: aim), typing: true);
    }
  }

  /// Myšlenková mapa (celá; jeden krok pro Zpět).
  void setMap(int prepId, List<PrepMapBranch> map) {
    final prep = byId(prepId);
    if (prep != null) update(prep.copyWith(map: map));
  }

  /// Název přípravy při psaní.
  void setTitle(int prepId, String title) {
    final prep = byId(prepId);
    if (prep != null) update(prep.copyWith(title: title), typing: true);
  }

  void remove(int id) {
    _set([
      for (final p in _list)
        if (p.id != id) p,
    ]);
    _history.remove(id);
    if (_versions.remove(id) != null) _saveVersions();
  }

  /// Přidá blok na konec, za blok [after], před blok [before], nebo na
  /// konec bodu osnovy [section] (před další bod).
  PrepBlock addBlock(
    int prepId,
    PrepBlockKind kind, {
    String text = '',
    String hint = '',
    Passage? passage,
    int? after,
    int? before,
    int? section,
  }) {
    final prep = byId(prepId)!;
    final block = PrepBlock(
      id: _newId(prep.blocks.map((b) => b.id)),
      kind: kind,
      text: text,
      hint: hint,
      passage: passage,
    );
    final blocks = [...prep.blocks];
    var at = blocks.length;
    if (after != null) {
      final i = blocks.indexWhere((b) => b.id == after);
      if (i >= 0) at = i + 1;
    } else if (before != null) {
      final i = blocks.indexWhere((b) => b.id == before);
      if (i >= 0) at = i;
    } else if (section != null) {
      final i = blocks.indexWhere((b) => b.id == section);
      if (i >= 0) {
        at = i + 1;
        while (at < blocks.length && blocks[at].kind != PrepBlockKind.heading) {
          at++;
        }
      }
    }
    blocks.insert(at, block);
    update(prep.copyWith(blocks: blocks));
    return block;
  }

  /// [typing] = text bloku z textového pole (viz [_set]).
  void updateBlock(int prepId, PrepBlock block, {bool typing = false}) {
    final prep = byId(prepId);
    if (prep == null) return;
    update(
      prep.copyWith(
        blocks: [for (final b in prep.blocks) b.id == block.id ? block : b],
      ),
      debounce: true,
      typing: typing,
    );
  }

  /// Uloží několik bloků najednou (např. rozvržení celé obrazovky).
  void updateBlocks(int prepId, List<PrepBlock> changed) {
    final prep = byId(prepId);
    if (prep == null) return;
    final changedById = {for (final b in changed) b.id: b};
    update(
      prep.copyWith(
        blocks: [for (final b in prep.blocks) changedById[b.id] ?? b],
      ),
      debounce: true,
      burst: true,
    );
  }

  void removeBlock(int prepId, int blockId) {
    final prep = byId(prepId);
    if (prep == null) return;
    update(
      prep.copyWith(
        blocks: [
          for (final b in prep.blocks)
            if (b.id != blockId) b,
        ],
      ),
    );
  }

  void moveBlock(int prepId, int from, int to) {
    final prep = byId(prepId);
    if (prep == null) return;
    final blocks = [...prep.blocks];
    // [to] je už upravený o odebranou položku (onReorderItem).
    final b = blocks.removeAt(from);
    blocks.insert(to.clamp(0, blocks.length), b);
    update(prep.copyWith(blocks: blocks));
  }

  /// Mapa osnovy: přesune blok (ne bod) před blok [before], nebo na konec
  /// bodu [section] (id bodu; null = úvod před prvním bodem).
  void moveBlockTo(int prepId, int blockId, {int? before, int? section}) {
    final prep = byId(prepId);
    if (prep == null || blockId == before) return;
    final blocks = [...prep.blocks];
    final i = blocks.indexWhere((b) => b.id == blockId);
    if (i < 0) return;
    final block = blocks.removeAt(i);
    var at = blocks.length;
    if (before != null) {
      final j = blocks.indexWhere((b) => b.id == before);
      if (j >= 0) at = j;
    } else {
      // Konec bodu = před dalším bodem (u úvodu před prvním bodem).
      var j = section == null
          ? 0
          : blocks.indexWhere((b) => b.id == section) + 1;
      if (section != null && j == 0) j = blocks.length;
      while (j < blocks.length && blocks[j].kind != PrepBlockKind.heading) {
        j++;
      }
      at = j;
    }
    blocks.insert(at, block);
    update(prep.copyWith(blocks: blocks));
  }

  /// Mapa osnovy: přesune celý bod i s jeho bloky před bod [before]
  /// (null = na konec).
  void moveSection(int prepId, int headingId, {int? before}) {
    final prep = byId(prepId);
    if (prep == null || headingId == before) return;
    final blocks = [...prep.blocks];
    final start = blocks.indexWhere((b) => b.id == headingId);
    if (start < 0 || blocks[start].kind != PrepBlockKind.heading) return;
    var end = start + 1;
    while (end < blocks.length && blocks[end].kind != PrepBlockKind.heading) {
      end++;
    }
    final section = blocks.sublist(start, end);
    blocks.removeRange(start, end);
    var at = blocks.length;
    if (before != null) {
      final j = blocks.indexWhere((b) => b.id == before);
      if (j >= 0) at = j;
    }
    blocks.insertAll(at, section);
    update(prep.copyWith(blocks: blocks));
  }

  /// Načte přípravu z jiného zařízení. [replace] = nahradí stejnou
  /// přípravu v tomto zařízení (stejné id); jinak se uloží jako nová kopie.
  Prep importPrep(Prep prep, {required bool replace}) {
    final Prep saved;
    if (replace) {
      saved = prep;
    } else {
      final id = _newId(_list.map((p) => p.id));
      saved = Prep(
        id: id,
        title: byId(prep.id) == null
            ? prep.title
            : '${prep.title} ($_copyLabel)'.trim(),
        kind: prep.kind,
        updated: DateTime.now(),
        date: prep.date,
        passages: prep.passages,
        blocks: prep.blocks,
        series: prep.series,
        scratch: prep.scratch,
        idea: prep.idea,
        aim: prep.aim,
        map: prep.map,
      );
    }
    _set([
      saved,
      for (final p in _list)
        if (p.id != saved.id) p,
    ]);
    return saved;
  }

  static const _copyLabel = 'kopie';

  List<Map<String, Object?>> exportList() => [
    for (final p in _list) p.toJson(),
  ];

  /// Ze zálohy: doplní přípravy, které tu ještě nejsou. Vrací počet nových.
  int importList(Object? json) {
    if (json is! List) return 0;
    final list = [..._list];
    var added = 0;
    for (final item in json) {
      final p = Prep.fromJson(item);
      if (p == null || list.any((e) => e.id == p.id)) continue;
      list.add(p);
      added++;
    }
    if (added > 0) {
      _set(list..sort((a, b) => b.updated.compareTo(a.updated)));
    }
    return added;
  }
}

class _PrepHistory {
  final undo = <Prep>[];
  final redo = <Prep>[];

  /// Kdy naposledy přibyla změna psaním (pro spojení do jednoho kroku).
  DateTime? lastBurst;
}

/// Proč byla verze uložena.
enum PrepVersionKind {
  auto('Automaticky'),
  manual('Uloženo ručně'),
  beforePreaching('Před kázáním'),
  beforeRestore('Před obnovením starší verze');

  const PrepVersionKind(this.label);
  final String label;
}

/// Uložená verze přípravy.
@immutable
class PrepVersion {
  const PrepVersion(this.time, this.kind, this.prep);

  final DateTime time;
  final PrepVersionKind kind;
  final Prep prep;

  Map<String, Object?> toJson() => {
    't': time.millisecondsSinceEpoch,
    'k': kind.name,
    'p': prep.toJson(),
  };

  static PrepVersion? fromJson(Object? json) {
    if (json is! Map || json['t'] is! int) return null;
    final prep = Prep.fromJson(json['p']);
    if (prep == null) return null;
    return PrepVersion(
      DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
      PrepVersionKind.values.asNameMap()[json['k']] ?? PrepVersionKind.auto,
      prep,
    );
  }
}

/// Soubor s jednou přípravou pro přenos na jiné zařízení.
Map<String, Object?> prepFileJson(Prep prep) => {
  'type': prepFileType,
  'version': 1,
  'prep': prep.toJson(),
};

const prepFileType = 'bible-prep';

/// Přípravy ze souboru: buď soubor jedné přípravy, nebo celá záloha
/// aplikace (vezmou se z ní přípravy). Neplatný soubor = prázdný seznam.
List<Prep> parsePrepFile(Object? json) {
  if (json is! Map) return const [];
  if (json['type'] == prepFileType) {
    return [?Prep.fromJson(json['prep'])];
  }
  if (json['preps'] case final List<Object?> list) {
    return [for (final p in list) ?Prep.fromJson(p)];
  }
  // Holá příprava (např. ručně uložený JSON).
  return [?Prep.fromJson(json)];
}

final prepProvider = NotifierProvider<PrepController, List<Prep>>(
  PrepController.new,
);
