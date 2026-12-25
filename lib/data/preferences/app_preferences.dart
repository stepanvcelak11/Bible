import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/bible_entities.dart';
import '../../domain/entities/reader_settings.dart';

/// Typovaný obal nad SharedPreferences pro drobná nastavení.
///
/// Instance se načte jednou při startu (`main`) a pak se čte synchronně,
/// takže aplikace naběhne rovnou na posledním místě čtení bez probliknutí.
/// Větší uživatelská data patří do `user.db`, ne sem.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _primaryTranslation = 'translation.primary';
  static const _secondaryTranslation = 'translation.secondary';
  static const _lastSecondaryTranslation = 'translation.lastSecondary';
  static const _readingPosition = 'reader.position';
  static const _readerTabs = 'reader.tabs';
  static const _readerActiveTab = 'reader.activeTab';
  static const _readerSettings = 'reader.settings';
  static const _memoryVerses = 'memory.verses';
  static const _prayers = 'prayers';
  static const _quizBest = 'quiz.best';
  static const _quizOfDay = 'quiz.day';
  static const _whatsNewSeen = 'whatsnew.seen';
  static const _searchTestament = 'search.testament';
  static const _searchByThought = 'search.thought';
  static const _splitView = 'shell.split';
  static const _preps = 'prep.items';
  static const _splitRatio = 'shell.splitRatio';
  static const _coursesDone = 'courses.done';

  String? get primaryTranslationId => _prefs.getString(_primaryTranslation);
  Future<void> setPrimaryTranslationId(String id) =>
      _prefs.setString(_primaryTranslation, id);

  /// Druhý překlad pro porovnání; `null` = porovnání vypnuto.
  String? get secondaryTranslationId => _prefs.getString(_secondaryTranslation);
  Future<void> setSecondaryTranslationId(String? id) => id == null
      ? _prefs.remove(_secondaryTranslation)
      : _prefs.setString(_secondaryTranslation, id);

  /// Naposledy použitý druhý překlad – po opětovném zapnutí porovnání se
  /// nabídne znovu.
  String? get lastSecondaryTranslationId =>
      _prefs.getString(_lastSecondaryTranslation);
  Future<void> setLastSecondaryTranslationId(String id) =>
      _prefs.setString(_lastSecondaryTranslation, id);

  VerseRef? get readingPosition =>
      VerseRef.tryDecode(_prefs.getString(_readingPosition));
  Future<void> setReadingPosition(VerseRef ref) =>
      _prefs.setString(_readingPosition, ref.encode());

  /// Čtecí karty (otevřená místa s překladem) a index aktivní karty.
  /// Formát položky: `kniha:kapitola:verš|překlad` (překlad je volitelný).
  List<(VerseRef, String?)> get readerTabs => [
    for (final s in _prefs.getStringList(_readerTabs) ?? const <String>[])
      if (VerseRef.tryDecode(s.split('|').first) case final ref?)
        (ref, s.contains('|') ? s.split('|')[1] : null),
  ];
  int get readerActiveTab => _prefs.getInt(_readerActiveTab) ?? 0;
  Future<void> setReaderTabs(List<(VerseRef, String?)> tabs, int active) async {
    await _prefs.setStringList(_readerTabs, [
      for (final (ref, translation) in tabs)
        translation == null ? ref.encode() : '${ref.encode()}|$translation',
    ]);
    await _prefs.setInt(_readerActiveTab, active);
  }

  /// Přípravy kázání a programů (JSON, viz `Prep`).
  List<String> get preps => _prefs.getStringList(_preps) ?? const [];
  Future<void> setPreps(List<String> value) =>
      _prefs.setStringList(_preps, value);

  /// Rozvržení obrazovky kázání (název `PrepLayout`).
  String? get prepLayout => _prefs.getString('prep.layout');
  Future<void> setPrepLayout(String value) =>
      _prefs.setString('prep.layout', value);

  /// Při kázání ukazovat rámečky oblastí pro klepnutí (zpět / dál).
  /// Zobrazení při kázání: jedna obrazovka / teď a dál / bylo, teď, bude.
  String? get prepPresentView => _prefs.getString('prep.presentView');
  Future<void> setPrepPresentView(String value) =>
      _prefs.setString('prep.presentView', value);

  bool get prepTapZones => _prefs.getBool('prep.tapZones') ?? true;
  Future<void> setPrepTapZones(bool value) =>
      _prefs.setBool('prep.tapZones', value);

  /// Co při kázání ukázat najednou (název `PrepSlideMode`).
  String? get prepSlideMode => _prefs.getString('prep.slideMode');
  Future<void> setPrepSlideMode(String value) =>
      _prefs.setString('prep.slideMode', value);

  /// Rozdělená obrazovka: Bible vedle Studia (nebo jiné sekce).
  bool get splitView => _prefs.getBool(_splitView) ?? false;
  Future<void> setSplitView(bool value) => _prefs.setBool(_splitView, value);

  /// Velikost celé aplikace (lupa, 0,5–1,5).
  double get uiScale => _prefs.getDouble('ui.scale') ?? 1;
  Future<void> setUiScale(double value) => _prefs.setDouble('ui.scale', value);

  /// Tempo řeči pro odhad délky kázání (slov za minutu).
  int get prepWordsPerMinute => _prefs.getInt('prep.wpm') ?? 135;
  Future<void> setPrepWordsPerMinute(int value) =>
      _prefs.setInt('prep.wpm', value);

  /// Vybírat a kopírovat text myší (null = podle zařízení).
  bool? get mouseSelection => _prefs.getBool('ui.mouseSelection');
  Future<void> setMouseSelection(bool value) =>
      _prefs.setBool('ui.mouseSelection', value);

  /// Ukazovat v přípravě pole „Hlavní myšlenka“.
  bool get prepShowIdea => _prefs.getBool('prep.showIdea') ?? true;
  Future<void> setPrepShowIdea(bool value) =>
      _prefs.setBool('prep.showIdea', value);

  /// Osnova přípravy po straně (na širokém displeji).
  bool get prepSideOutline => _prefs.getBool('prep.sideOutline') ?? true;
  Future<void> setPrepSideOutline(bool value) =>
      _prefs.setBool('prep.sideOutline', value);

  /// Sbalené body osnovy (JSON: id přípravy → id bodů).
  String? get prepFolded => _prefs.getString('prep.folded');
  Future<void> setPrepFolded(String value) =>
      _prefs.setString('prep.folded', value);

  /// Uložené verze příprav (JSON: id přípravy → seznam verzí).
  String? get prepVersions => _prefs.getString('prep.versions');
  Future<void> setPrepVersions(String value) =>
      _prefs.setString('prep.versions', value);

  /// Skryté části aplikace (viz `UiPart`).
  List<String> get hiddenParts => _prefs.getStringList('ui.hidden') ?? const [];
  Future<void> setHiddenParts(List<String> value) =>
      _prefs.setStringList('ui.hidden', value);

  /// Uložená rozložení obrazovky (JSON, viz `Workspace`).
  List<String> get workspaces =>
      _prefs.getStringList('shell.workspaces') ?? const [];
  Future<void> setWorkspaces(List<String> value) =>
      _prefs.setStringList('shell.workspaces', value);

  /// Připnuté položky na obrazovce Dnes („prep:123“, „series:Název“).
  List<String> get pins => _prefs.getStringList('home.pins') ?? const [];
  Future<void> setPins(List<String> value) =>
      _prefs.setStringList('home.pins', value);

  /// Panely rozdělené obrazovky prohozené (dvojklik na předěl).
  bool get splitSwapped => _prefs.getBool('shell.splitSwapped') ?? false;
  Future<void> setSplitSwapped(bool value) =>
      _prefs.setBool('shell.splitSwapped', value);

  /// Co je v rozdělené obrazovce vedle (název `AppTab`, výchozí Bible).
  String? get splitCompanion => _prefs.getString('shell.splitCompanion');
  Future<void> setSplitCompanion(String value) =>
      _prefs.setString('shell.splitCompanion', value);

  /// Podíl prostoru pro Bibli v rozdělené obrazovce (0,3–0,7).
  double get splitRatio => _prefs.getDouble(_splitRatio) ?? 0.5;
  Future<void> setSplitRatio(double value) =>
      _prefs.setDouble(_splitRatio, value);

  /// Poslední verze přehledu „Co je nového“, kterou uživatel viděl.
  int get whatsNewSeen => _prefs.getInt(_whatsNewSeen) ?? 0;
  Future<void> setWhatsNewSeen(int version) =>
      _prefs.setInt(_whatsNewSeen, version);

  /// Verše k učení nazpaměť (zakódované, viz `MemoryVerse`).
  List<String> get memoryVerses =>
      _prefs.getStringList(_memoryVerses) ?? const [];
  Future<void> setMemoryVerses(List<String> values) =>
      _prefs.setStringList(_memoryVerses, values);

  /// Dokončené lekce kurzů („kurz:index“).
  List<String> get coursesDone =>
      _prefs.getStringList(_coursesDone) ?? const [];
  Future<void> setCoursesDone(List<String> values) =>
      _prefs.setStringList(_coursesDone, values);

  /// Modlitební seznam (každá položka jako JSON, viz `Prayer`).
  List<String> get prayers => _prefs.getStringList(_prayers) ?? const [];
  Future<void> setPrayers(List<String> values) =>
      _prefs.setStringList(_prayers, values);

  /// Nejlepší výsledky kvízu podle kategorie (`all` = vše).
  Map<String, int> get quizBest => {
    for (final s in _prefs.getStringList(_quizBest) ?? const <String>[])
      if (s.split(':') case [final k, final v] when int.tryParse(v) != null)
        k: int.parse(v),
  };
  Future<void> setQuizBest(Map<String, int> values) => _prefs.setStringList(
    _quizBest,
    [for (final e in values.entries) '${e.key}:${e.value}'],
  );

  /// Odpověď na otázku dne: „rrrrmmdd|odpověď“.
  String? get quizOfDay => _prefs.getString(_quizOfDay);
  Future<void> setQuizOfDay(String value) =>
      _prefs.setString(_quizOfDay, value);

  ReaderSettings get readerSettings {
    final raw = _prefs.getString(_readerSettings);
    if (raw == null) return const ReaderSettings();
    try {
      return ReaderSettings.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      return const ReaderSettings();
    } on TypeError {
      return const ReaderSettings();
    }
  }

  Future<void> setReaderSettings(ReaderSettings settings) =>
      _prefs.setString(_readerSettings, jsonEncode(settings.toJson()));

  /// Poslední filtr hledání: `null` = celá Bible, jinak 'OT' / 'NT'.
  String? get searchTestament => _prefs.getString(_searchTestament);
  Future<void> setSearchTestament(String? code) => code == null
      ? _prefs.remove(_searchTestament)
      : _prefs.setString(_searchTestament, code);

  /// Hledat podle myšlenky (místo přesných slov).
  bool get searchByThought => _prefs.getBool(_searchByThought) ?? false;
  Future<void> setSearchByThought(bool on) =>
      _prefs.setBool(_searchByThought, on);

  // --- Studijní balíček --------------------------------------------------------
  static const _studyVersion = 'study.version';

  /// Verze nainstalovaného studijního balíčku (`null` = nenainstalován).
  String? get studyVersion => _prefs.getString(_studyVersion);
  Future<void> setStudyVersion(String? v) => v == null
      ? _prefs.remove(_studyVersion)
      : _prefs.setString(_studyVersion, v);

  // --- Plán čtení --------------------------------------------------------------
  static const _planId = 'plan.id';
  static const _planStart = 'plan.start';
  static const _planDone = 'plan.done';

  String? get planId => _prefs.getString(_planId);
  DateTime? get planStart =>
      DateTime.tryParse(_prefs.getString(_planStart) ?? '');
  Set<int> get planDone => {
    for (final s in _prefs.getStringList(_planDone) ?? const <String>[])
      ?int.tryParse(s),
  };

  Future<void> setPlan(String? id, {DateTime? start}) async {
    if (id == null) {
      await _prefs.remove(_planId);
      await _prefs.remove(_planStart);
    } else {
      await _prefs.setString(_planId, id);
      await _prefs.setString(
        _planStart,
        (start ?? DateTime.now()).toIso8601String(),
      );
    }
    await _prefs.remove(_planDone);
  }

  Future<void> setPlanDone(Set<int> days) => _prefs.setStringList(_planDone, [
    for (final d in days.toList()..sort()) '$d',
  ]);

  // --- Hledání -----------------------------------------------------------------
  static const _recentSearches = 'search.recent';

  List<String> get recentSearches =>
      _prefs.getStringList(_recentSearches) ?? const [];

  Future<void> addRecentSearch(String query) {
    final list = [query, ...recentSearches.where((q) => q != query)];
    return _prefs.setStringList(_recentSearches, list.take(8).toList());
  }

  Future<void> clearRecentSearches() => _prefs.remove(_recentSearches);

  // --- Čtečka ------------------------------------------------------------------
  static const _onboardingDone = 'app.onboardingDone';

  bool get onboardingDone => _prefs.getBool(_onboardingDone) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingDone, true);

  // --- Záloha ------------------------------------------------------------------
  static const _lastBackup = 'backup.last';

  /// Kdy se naposledy ukládala záloha.
  DateTime? get lastBackup =>
      DateTime.tryParse(_prefs.getString(_lastBackup) ?? '');
  Future<void> setLastBackup(DateTime at) =>
      _prefs.setString(_lastBackup, at.toIso8601String());

  /// Nastavení a pokrok, které patří do zálohy (vedle dat v databázi):
  /// vzhled čtečky, plán čtení, kurzy, kvíz, rozvržení kázání, překlad.
  static const _backupKeys = [
    _readerSettings,
    _planId,
    _planStart,
    _planDone,
    _coursesDone,
    _quizBest,
    _primaryTranslation,
    'prep.layout',
    'prep.slideMode',
    'prep.tapZones',
    'prep.presentView',
    'ui.hidden',
  ];

  Map<String, Object?> exportSettings() => {
    for (final k in _backupKeys)
      if (_prefs.get(k) case final v?) k: v is List ? [...v] : v,
  };

  /// Obnoví nastavení ze zálohy, aniž by přepsalo to, co v zařízení už je:
  /// kurzy se sloučí, z kvízu zůstane lepší výsledek, plán čtení se převezme
  /// (je-li stejný, sloučí se splněné dny) a vzhled jen tam, kde ještě
  /// nebyl nastaven. Vrátí počet obnovených položek.
  Future<int> importSettings(Object? json) async {
    if (json is! Map) return 0;
    var n = 0;
    List<String> strings(Object? v) => [
      if (v is List)
        for (final x in v)
          if (x is String) x,
    ];

    final before = coursesDone.toSet();
    final courses = {...before, ...strings(json[_coursesDone])};
    if (courses.length > before.length) {
      n += courses.length - before.length;
      await setCoursesDone(courses.toList()..sort());
    }

    final best = {...quizBest};
    var better = false;
    for (final s in strings(json[_quizBest])) {
      if (s.split(':') case [final k, final v] when int.tryParse(v) != null) {
        final score = int.parse(v);
        if (score > (best[k] ?? -1)) {
          best[k] = score;
          better = true;
          n++;
        }
      }
    }
    if (better) await setQuizBest(best);

    if (json[_planId] case final String id
        when planId == null || planId == id) {
      final current = planId == id ? planDone : <int>{};
      final done = {
        ...current,
        for (final d in strings(json[_planDone])) ?int.tryParse(d),
      };
      if (planId == null) {
        await _prefs.setString(_planId, id);
        await _prefs.setString(_planStart, switch (json[_planStart]) {
          final String s when DateTime.tryParse(s) != null => s,
          _ => DateTime.now().toIso8601String(),
        });
        n++;
      }
      n += done.length - current.length;
      await setPlanDone(done);
    }

    for (final k in [
      _readerSettings,
      _primaryTranslation,
      'prep.layout',
      'prep.slideMode',
    ]) {
      if (json[k] case final String v when !_prefs.containsKey(k)) {
        await _prefs.setString(k, v);
        n++;
      }
    }
    if (json['prep.tapZones'] case final bool v
        when !_prefs.containsKey('prep.tapZones')) {
      await _prefs.setBool('prep.tapZones', v);
    }
    if (json['ui.hidden'] case final List<Object?> v
        when !_prefs.containsKey('ui.hidden')) {
      await _prefs.setStringList('ui.hidden', strings(v));
    }
    return n;
  }
}
