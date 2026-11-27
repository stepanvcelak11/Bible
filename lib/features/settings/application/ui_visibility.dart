import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/providers.dart';

/// Část aplikace, kterou si člověk může skrýt (sekce v navigaci, karta na
/// obrazovce Dnes, nástroj ve Studiu). [key] se ukládá do nastavení.
class UiPart {
  const UiPart(this.key, this.label);

  final String key;
  final String label;
}

/// Klíč nástroje/dlaždice ve Studiu (podle jejího názvu).
String studyPartKey(String title) => 'study:$title';

/// Vše, co jde skrýt, po skupinách (pro obrazovku „Co zobrazovat“).
const uiPartGroups = <(String, List<UiPart>)>[
  (
    S.uiGroupSections,
    [
      UiPart('tab.today', S.tabToday),
      UiPart('tab.study', S.tabStudy),
      UiPart('tab.search', S.tabSearch),
      UiPart('tab.journal', S.tabJournal),
    ],
  ),
  (
    S.uiGroupToday,
    [
      UiPart('today.verse', S.verseOfDay),
      UiPart('today.quick', S.quickAccess),
      UiPart('today.reading', S.myReading),
      UiPart('today.situations', S.situations),
      UiPart('today.forToday', S.forToday),
      UiPart('today.study', S.todayStudy),
    ],
  ),
  (
    S.uiGroupStudyMain,
    [
      UiPart('study.courses', S.studyStepByStep),
      UiPart('study:${S.topics}', S.topics),
      UiPart('study:${S.exploreIntros}', S.exploreIntros),
      UiPart('study:${S.people}', S.people),
      UiPart('study:${S.situations}', S.situations),
      UiPart('study:${S.exploreMaps}', S.exploreMaps),
      UiPart('study:${S.timeline}', S.timeline),
    ],
  ),
  (
    S.uiGroupStudyTools,
    [
      UiPart('study:${S.connections}', S.connections),
      UiPart('study:${S.familyTree}', S.familyTree),
      UiPart('study:${S.plans}', S.plans),
      UiPart('study:${S.harmony}', S.harmony),
      UiPart('study:${S.tables}', S.tables),
      UiPart('study:${S.applicationNotes}', S.applicationNotes),
      UiPart('study:${S.exploreStudy}', S.exploreStudy),
      UiPart('study:${S.prayers}', S.prayers),
      UiPart('study:${S.lectio}', S.lectio),
      UiPart('study:${S.churchYear}', S.churchYear),
      UiPart('study:${S.memory}', S.memory),
      UiPart('study:${S.calendar}', S.calendar),
      UiPart('study:${S.readingPlans}', S.readingPlans),
      UiPart('study:${S.prepsShort}', S.prepsShort),
      UiPart('study:${S.quiz}', S.quiz),
      UiPart('study:${S.exploreTranslations}', S.exploreTranslations),
    ],
  ),
];

/// Předvolba „Jednodušší“: čtení, kázání, modlitba – bez ostatního.
const simplerHidden = {
  'today.situations',
  'today.forToday',
  'today.study',
  'study.courses',
  'study:${S.exploreIntros}',
  'study:${S.timeline}',
  'study:${S.connections}',
  'study:${S.familyTree}',
  'study:${S.plans}',
  'study:${S.harmony}',
  'study:${S.tables}',
  'study:${S.applicationNotes}',
  'study:${S.exploreStudy}',
  'study:${S.lectio}',
  'study:${S.churchYear}',
  'study:${S.memory}',
  'study:${S.quiz}',
  'study:${S.exploreTranslations}',
};

/// Skryté části aplikace (klíče [UiPart]).
class HiddenParts extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.read(appPreferencesProvider).hiddenParts.toSet();

  void _set(Set<String> value) {
    state = value;
    ref.read(appPreferencesProvider).setHiddenParts(value.toList()..sort());
  }

  void toggle(String key) =>
      _set(state.contains(key) ? ({...state}..remove(key)) : {...state, key});

  void setAll(Set<String> hidden) => _set(hidden);
}

final hiddenPartsProvider = NotifierProvider<HiddenParts, Set<String>>(
  HiddenParts.new,
);

/// Je část vidět? (Pro `ref.watch` v obrazovkách.)
bool partVisible(Set<String> hidden, String key) => !hidden.contains(key);
