import 'package:bible_reader/app.dart';
import 'package:bible_reader/core/providers.dart';
import 'package:bible_reader/domain/entities/bible_entities.dart';
import 'package:bible_reader/domain/entities/user_entities.dart';
import 'package:bible_reader/domain/entities/reader_settings.dart';
import 'package:bible_reader/features/connections/presentation/bible_tree_view.dart';
import 'package:bible_reader/features/content/application/content_providers.dart';
import 'package:bible_reader/features/illustrations/presentation/illustration_view.dart';
import 'package:bible_reader/features/progress/presentation/progress_screen.dart';
import 'package:bible_reader/features/content/presentation/quiz_screen.dart';
import 'package:bible_reader/features/prayer/application/prayer_controller.dart';
import 'package:bible_reader/features/today/application/today_providers.dart';
import 'package:bible_reader/features/memory/application/memory_controller.dart';
import 'package:bible_reader/features/reader/application/reader_state.dart';
import 'package:bible_reader/features/reader/application/reader_tabs_controller.dart';
import 'package:bible_reader/features/reader/application/reading_position_controller.dart';
import 'package:bible_reader/features/reader/presentation/verse_image_sheet.dart';
import 'package:bible_reader/features/settings/application/reader_settings_controller.dart';
import 'package:bible_reader/features/study/presentation/study_hub_screen.dart';
import 'package:bible_reader/features/search/presentation/app_search_index.dart';
import 'package:bible_reader/features/study/application/study_providers.dart';
import 'package:bible_reader/features/study/application/course_progress.dart';
import 'package:bible_reader/features/shell/home_shell.dart';
import 'package:bible_reader/features/reader/presentation/reader_screen.dart';
import 'package:bible_reader/features/prep/application/prep_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bible_reader/features/translations/application/translation_controller.dart';

import 'package:bible_reader/features/shell/quick_access.dart';
import 'package:bible_reader/features/prep/presentation/prep_screen.dart'
    show
        PrepEditorScreen,
        PrepScratchScreen,
        PrepPreviewScreen,
        PrepListScreen,
        openPreps,
        prepShowIdeaProvider,
        PrepPresentScreen,
        PrepMapScreen,
        PrepTimerScreen,
        prepOutlineTimed,
        prepMapBubbleRects;

import 'package:bible_reader/features/settings/application/ui_visibility.dart';

import 'package:bible_reader/features/progress/presentation/bible_map_screen.dart';

import 'package:bible_reader/domain/entities/content_entities.dart';

import 'package:bible_reader/core/widgets/ui_zoom.dart';

import 'package:bible_reader/features/search/presentation/search_screen.dart';

import 'package:bible_reader/features/journal/presentation/journal_screen.dart';

import 'package:bible_reader/features/navigation/presentation/book_picker_screen.dart';

import '../helpers/test_databases.dart';

void main() {
  late ProviderContainer container;

  Future<void> pumpApp(
    WidgetTester tester, {
    VerseRef? at,
    bool openBible = true,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    container = (await tester.runAsync(createTestContainer))!;
    if (at != null) container.read(readingPositionProvider.notifier).goTo(at);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const BibleApp()),
    );
    await settle(tester);
    if (openBible) {
      await tester.tap(find.text('Bible'));
      await settle(tester);
    }
  }

  appTest('rozdělená obrazovka: Bible a další sekce zároveň', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16), openBible: false);
    container.read(splitViewProvider.notifier).set(true);
    await settle(tester);
    expect(find.byType(ReaderScreen), findsOneWidget);
    expect(find.text('VERŠ DNE'), findsOneWidget);
    await tester.tap(find.text('Studium'));
    await settle(tester);
    expect(find.byType(StudyHubScreen), findsOneWidget);
    expect(find.byType(ReaderScreen), findsOneWidget);
    // Výběr sekce mění jen druhý panel, Bible zůstává.
    await tester.tap(find.text('Deník'));
    await settle(tester);
    expect(find.byType(ReaderScreen), findsOneWidget);
    expect(container.read(shellTabProvider), AppTab.journal);
    // Dvojklik na předěl panely prohodí (Bible z horní půlky dolů).
    final before = tester.getCenter(find.byType(ReaderScreen)).dy;
    final grip = tester.getCenter(find.byTooltip('Co je vedle').first);
    final at = Offset(tester.view.physicalSize.width / 6, grip.dy);
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(at);
    await settle(tester);
    expect(tester.getCenter(find.byType(ReaderScreen)).dy, greaterThan(before));
    // „Bible“ v navigaci = zpět na celou obrazovku.
    await tester.tap(find.text('Bible').last);
    await settle(tester);
    expect(container.read(splitViewProvider), isFalse);
    expect(container.read(shellTabProvider), AppTab.bible);
  });

  appTest('uložené rozložení a připnutá příprava na Dnes', (tester) async {
    await pumpApp(tester, openBible: false);
    final prep = container
        .read(prepProvider.notifier)
        .create(title: 'Dobrý pastýř');
    container
        .read(workspacesProvider.notifier)
        .save(
          Workspace(
            name: 'Kázání + Bible',
            split: true,
            tab: AppTab.study,
            companion: AppTab.bible,
            prepId: prep.id,
          ),
        );
    container.read(pinsProvider.notifier).toggle(prepPinKey(prep.id));
    await settle(tester);
    expect(find.text('RYCHLÝ PŘÍSTUP'), findsOneWidget);
    expect(find.text('Dobrý pastýř'), findsOneWidget);
    await tester.tap(find.text('Kázání + Bible'));
    await settle(tester);
    expect(container.read(splitViewProvider), isTrue);
    expect(find.byType(PrepEditorScreen), findsOneWidget);
    expect(find.byType(ReaderScreen), findsOneWidget);
  });

  appTest('rychle zapsat: modlitba a poznámka odkudkoli', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16), openBible: false);
    await tester.tap(find.byTooltip('Rychle zapsat'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Modlitba'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Za nemocnou sestru');
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    expect(container.read(prayerProvider).first.text, 'Za nemocnou sestru');
    // Poznámka k místu, kde se čte (až zmizí oznámení nad lištou).
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    await tester.tap(find.byTooltip('Rychle zapsat'));
    await settle(tester);
    expect(find.text('K místu, kde čtete: Jan 3,16'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Bůh miluje svět');
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    final notes = (await tester.runAsync(
      () => container.read(userDataRepositoryProvider).watchAllNotes().first,
    ))!;
    expect(notes.single.body, 'Bůh miluje svět');
    expect(notes.single.ref, const VerseRef(43, 3, 16));
  });

  appTest('klávesové zkratky', (tester) async {
    await pumpApp(tester, openBible: false);
    Future<void> ctrl(LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
    }

    await ctrl(LogicalKeyboardKey.digit3);
    expect(container.read(shellTabProvider), AppTab.study);
    await ctrl(LogicalKeyboardKey.keyK);
    expect(container.read(shellTabProvider), AppTab.search);
    await ctrl(LogicalKeyboardKey.keyJ);
    expect(find.text('Rychle zapsat'), findsWidgets);
  });

  appTest('co zobrazovat: skrytá sekce a karty', (tester) async {
    await pumpApp(tester, openBible: false);
    expect(find.text('Hledat'), findsWidgets);
    final hidden = container.read(hiddenPartsProvider.notifier);
    hidden.toggle('tab.search');
    hidden.toggle('today.verse');
    await settle(tester);
    expect(find.text('Hledat'), findsNothing);
    expect(find.text('VERŠ DNE'), findsNothing);
    // Skrytá otevřená sekce → zpět do Bible.
    await tester.tap(find.text('Deník'));
    await settle(tester);
    hidden.toggle('tab.journal');
    await settle(tester);
    expect(container.read(shellTabProvider), AppTab.bible);
    hidden.setAll(simplerHidden);
    await settle(tester);
    expect(container.read(hiddenPartsProvider), simplerHidden);
  });

  appTest('mapa Bible: vrstvy a kapitoly knihy', (tester) async {
    await pumpApp(tester, openBible: false);
    container
        .read(prepProvider.notifier)
        .create(title: 'Gn', passages: const [Passage(1, 2, 0, 0)]);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const BibleMapScreen()));
    await settle(tester);
    expect(find.text('Mapa Bible'), findsOneWidget);
    await tester.tap(find.text('Kázání'));
    await settle(tester);
    expect(find.textContaining('Kapitoly v přípravách: 1'), findsOneWidget);
    await tester.tap(find.byTooltip(container.read(booksProvider).first.name));
    await settle(tester);
    expect(
      find.text('Klepnutím na kapitolu ji otevřete v Bibli.'),
      findsOneWidget,
    );
  });

  appTest('kalendář: kázání, svátky a plánování', (tester) async {
    await pumpApp(tester, openBible: false);
    final ctrl = container.read(prepProvider.notifier);
    final now = DateTime.now();
    final p = ctrl.create(title: 'Nedělní kázání');
    ctrl.update(p.copyWith(date: () => DateTime(now.year, now.month, now.day)));
    await tester.tap(find.byTooltip('Kalendář'));
    await settle(tester);
    expect(find.text('Nedělní kázání'), findsOneWidget);
    await tester.tap(find.byTooltip('Další měsíc'));
    await settle(tester);
    await tester.tap(find.text('15'));
    await settle(tester);
    await tester.tap(find.textContaining('Naplánovat kázání'));
    await settle(tester);
    final planned = container.read(prepProvider).first;
    expect(planned.date!.day, 15);
    expect(find.byType(PrepEditorScreen), findsOneWidget);
  });

  appTest('velikost aplikace jako lupa', (tester) async {
    await pumpApp(tester, openBible: false);
    double width() =>
        MediaQuery.sizeOf(tester.element(find.byType(HomeShell))).width;
    final normal = width();
    container.read(uiScaleProvider.notifier).set(0.8);
    await settle(tester);
    // Menší aplikace = víc místa (jako oddálení v prohlížeči).
    expect(width(), closeTo(normal / 0.8, 0.5));
    container.read(uiScaleProvider.notifier).set(1);
    await settle(tester);
    expect(width(), closeTo(normal, 0.5));
  });

  appTest('příprava: zápisník a náhled vedle editoru', (tester) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    final prep = container
        .read(prepProvider.notifier)
        .create(title: 'Dobrý pastýř', template: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PrepEditorScreen(prepId: prep.id),
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('Zobrazit nabídku').last);
    await settle(tester);
    await tester.tap(find.text('Zápisník vedle'));
    await settle(tester);
    expect(container.read(splitViewProvider), isTrue);
    expect(find.byType(PrepEditorScreen), findsOneWidget);
    expect(find.byType(PrepScratchScreen), findsOneWidget);
    // Napsat dva odstavce, první přenést do přípravy jako otázku.
    final field = find.descendant(
      of: find.byType(PrepScratchScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Kdo je můj pastýř?\n\nDalší myšlenka');
    await tester.tap(field);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'Kdo je můj pastýř?\n\nDalší myšlenka',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('Přenést odstavec do přípravy jako…'));
    await settle(tester);
    await tester.tap(find.text('Otázka').last);
    await settle(tester);
    final now = container.read(prepProvider.notifier).byId(prep.id)!;
    expect(now.blocks.last.text, 'Kdo je můj pastýř?');
    expect(now.blocks.last.kind, PrepBlockKind.question);
    expect(now.scratch, 'Další myšlenka');
    // Náhled vedle místo zápisníku.
    await tester.tap(
      find.descendant(
        of: find.descendant(
          of: find.byType(PrepEditorScreen),
          matching: find.byType(AppBar),
        ),
        matching: find.byTooltip('Zobrazit nabídku'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Náhled vedle (listovat)'));
    await settle(tester);
    expect(find.byType(PrepPreviewScreen), findsOneWidget);
    expect(find.text('Kdo je můj pastýř?'), findsWidgets);
    // Úprava jinde (druhá polovina) se v editoru projeví.
    container.read(prepProvider.notifier).setTitle(prep.id, 'Pastýř a ovce');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(PrepEditorScreen),
        matching: find.text('Pastýř a ovce'),
      ),
      findsOneWidget,
    );
  });

  appTest('příprava: osnova, sbalení, myšlenka, lomítko, zpět, verze', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    final ctrl = container.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'Dobrý pastýř');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PrepEditorScreen(prepId: prep.id),
      ),
    );
    await settle(tester);
    PrepBlock heading(int i) => ctrl
        .byId(prep.id)!
        .blocks
        .where((b) => b.kind == PrepBlockKind.heading)
        .elementAt(i);
    // Hlavní myšlenka nahoře.
    await tester.enterText(
      find.widgetWithText(TextField, 'O čem to kázání je – jednou větou?'),
      'Ježíš zná své ovce',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(ctrl.byId(prep.id)!.idea, 'Ježíš zná své ovce');
    // Osnova po straně: všechny body; sbalit vše skryje obsah bodů.
    expect(find.text('Osnova'), findsOneWidget);
    expect(find.text('4.'), findsOneWidget);
    await tester.tap(find.byTooltip('Sbalit vše'));
    await settle(tester);
    expect(find.text('Čím zaujmout? O čem to dnes bude?'), findsNothing);
    await tester.tap(find.byTooltip('Rozbalit vše'));
    await settle(tester);
    // Skok z osnovy na poslední bod.
    final last = heading(5);
    await tester.tap(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.text(last.text),
      ),
    );
    await settle(tester);
    expect(find.text(last.hint), findsOneWidget);
    // Lomítko: „/J 3,16“ + Enter v textu bodu vloží verš za bod.
    final body = find.widgetWithText(TextField, last.hint);
    await tester.tap(body);
    await settle(tester);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '/J 3,16',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    await settle(tester);
    expect(find.text('Vložit verš Jan 3,16'), findsOneWidget);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '/J 3,16\n',
        selection: TextSelection.collapsed(offset: 8),
      ),
    );
    await settle(tester);
    var blocks = ctrl.byId(prep.id)!.blocks;
    final at = blocks.indexWhere((b) => b.id == last.id);
    expect(blocks[at + 1].passage, const Passage(43, 3, 16, 16));
    expect(blocks[at].body, '');
    // Zpět vrátí vložení, Znovu ho vrátí zpátky.
    await tester.tap(find.byTooltip('Zpět (Ctrl+Z)'));
    await settle(tester);
    blocks = ctrl.byId(prep.id)!.blocks;
    expect(blocks.where((b) => b.passage != null), isEmpty);
    await tester.tap(find.byTooltip('Znovu (Ctrl+Y)'));
    await settle(tester);
    expect(
      ctrl.byId(prep.id)!.blocks.where((b) => b.passage != null),
      hasLength(1),
    );
    // Hlavní myšlenka jde vypnout.
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Zobrazit nabídku'),
      ),
    );
    await settle(tester);
    await tester.tap(
      find.text('Ukazovat hlavní myšlenku'),
      warnIfMissed: false,
    );
    await settle(tester);
    expect(container.read(prepShowIdeaProvider), isFalse);
    // Historie verzí: uložit ručně a obnovit.
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Zobrazit nabídku'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Historie verzí'));
    await settle(tester);
    await tester.tap(find.text('Uložit verzi teď'));
    await settle(tester);
    expect(find.textContaining('Uloženo ručně'), findsOneWidget);
    ctrl.setTitle(prep.id, 'Jiný název');
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.textContaining('Uloženo ručně'));
    await settle(tester);
    await tester.tap(find.text('Obnovit tuto verzi'));
    await settle(tester);
    await tester.tap(find.text('Obnovit tuto verzi').last);
    await settle(tester);
    expect(ctrl.byId(prep.id)!.title, 'Dobrý pastýř');
    expect(ctrl.versions(prep.id).first.kind, PrepVersionKind.beforeRestore);
  });

  appTest('kázání: bylo · teď · bude, klepnutím o krok dál a zpět', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await container.read(appPreferencesProvider).setPrepPresentView('three');
    final ctrl = container.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'Pastýř', template: false);
    for (final t in ['První myšlenka', 'Druhá myšlenka', 'Třetí myšlenka']) {
      ctrl.addBlock(prep.id, PrepBlockKind.note, text: t);
    }
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PrepPresentScreen(prepId: prep.id),
      ),
    );
    await settle(tester);
    expect(find.textContaining('TEĎ  ·  1. Pastýř'), findsOneWidget);
    expect(find.textContaining('DÁL  ·  2. První myšlenka'), findsOneWidget);
    // Klepnutí vpravo: o obrazovku dál, předchozí je vlevo.
    await tester.tapAt(const Offset(1000, 400));
    await settle(tester);
    expect(find.textContaining('BYLO  ·  1. Pastýř'), findsOneWidget);
    expect(find.textContaining('TEĎ  ·  2. První myšlenka'), findsOneWidget);
    expect(find.textContaining('DÁL  ·  3. Druhá myšlenka'), findsOneWidget);
    // Klepnutí vlevo: zpět.
    await tester.tapAt(const Offset(100, 400));
    await settle(tester);
    expect(find.textContaining('TEĎ  ·  1. Pastýř'), findsOneWidget);
  });

  test('myšlenková mapa: bubliny se nepřekrývají ani při plné mapě', () {
    for (final branches in [3, 8, 12]) {
      for (final perBranch in [0, 1, 4, 9]) {
        final map = [
          for (var i = 0; i < branches; i++)
            PrepMapBranch(
              'Větev $i',
              items: [for (var j = 0; j < perBranch; j++) 'Myšlenka $j'],
            ),
        ];
        final rects = prepMapBubbleRects(map);
        for (var a = 0; a < rects.length; a++) {
          for (var b = a + 1; b < rects.length; b++) {
            expect(
              rects[a].overlaps(rects[b]),
              isFalse,
              reason: '$branches větví × $perBranch: $a a $b',
            );
          }
        }
      }
    }
  });

  appTest('příprava: zkoumání textu s časovačem', (tester) async {
    await pumpApp(tester, openBible: false);
    final ctrl = container.read(prepProvider.notifier);
    final prep = ctrl.create(title: 'Studium', template: false);
    final outline = prepOutlines.firstWhere(
      (o) => o.$1 == 'Zkoumání textu za 15 minut',
    );
    expect(prepOutlineTimed(outline.$3), isTrue);
    expect(prepOutlineTimed(prepOutlines.first.$3), isFalse);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PrepTimerScreen(
          prepId: prep.id,
          title: outline.$1,
          items: outline.$3,
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Čtení v překladech'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    await tester.tap(find.text('Spustit'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:57'), findsOneWidget);
    await tester.tap(find.text('Pozastavit'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'ČEP a BKR se liší');
    await tester.tap(find.text('Dál: Žánr a okolí'));
    await settle(tester);
    expect(find.text('3:00'), findsOneWidget);
    await tester.tap(find.text('Vložit do přípravy').first);
    await settle(tester);
    final blocks = ctrl.byId(prep.id)!.blocks;
    expect(blocks.map((b) => b.text), [
      'Čtení v překladech',
      'Žánr a okolí',
      'Reálie a křížové odkazy',
      'Struktura a pointa',
    ]);
    expect(blocks.first.body, 'ČEP a BKR se liší');
  });

  appTest('příprava: myšlenková mapa, hledání, přehled, do osnovy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    final ctrl = container.read(prepProvider.notifier);
    final prep = ctrl.create(
      title: 'Pastýř',
      template: false,
      passages: const [Passage(43, 3, 16, 16)],
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(builder: (_) => PrepMapScreen(prepId: prep.id)),
    );
    await settle(tester);
    // Výchozí větve kolem hlavní myšlenky.
    for (final t in ['Téma', 'Texty', 'Co si odnést', 'Kroky']) {
      expect(find.text(t), findsOneWidget);
    }
    // Hlavní myšlenka uprostřed.
    await tester.tap(find.text('Hlavní myšlenka – klepněte a napište'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Pastýř zná ovce');
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    expect(ctrl.byId(prep.id)!.idea, 'Pastýř zná ovce');
    // Myšlenka do větve přes „+“.
    await tester.tap(find.byTooltip('Přidat myšlenku: Texty'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'J 10,11');
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    await tester.tap(find.byTooltip('Přidat myšlenku: Kroky'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Zavolat sousedovi');
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    final map = ctrl.byId(prep.id)!.map;
    // Texty přípravy jsou ve větvi Texty rovnou.
    expect(map.firstWhere((b) => b.title == 'Texty').items, [
      'Jan 3,16',
      'J 10,11',
    ]);
    expect(find.text('Zavolat sousedovi'), findsOneWidget);
    // Přesun myšlenky do jiné větve.
    await tester.tap(find.text('Zavolat sousedovi'));
    await settle(tester);
    await tester.tap(find.text('Přesunout'));
    await settle(tester);
    await tester.tap(find.text('Aplikace v životě').last);
    await settle(tester);
    final moved = ctrl.byId(prep.id)!.map;
    expect(moved.firstWhere((b) => b.title == 'Kroky').items, isEmpty);
    expect(moved.firstWhere((b) => b.title == 'Aplikace v životě').items, [
      'Zavolat sousedovi',
    ]);
    // Hledání v mapě.
    await tester.tap(find.byTooltip('Hledat v mapě'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'soused');
    await settle(tester);
    expect(find.text('1 shoda'), findsOneWidget);
    await tester.tap(find.byTooltip('Zavřít'));
    await settle(tester);
    // Přehled (shrnutí) a převod do osnovy.
    await tester.tap(find.text('Přehled'));
    await settle(tester);
    expect(find.text('• Zavolat sousedovi'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Zobrazit nabídku'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Převést do osnovy'));
    await settle(tester);
    await tester.tap(find.text('Převést do osnovy').last);
    await settle(tester);
    final blocks = ctrl.byId(prep.id)!.blocks.skip(1).toList();
    expect(blocks.map((b) => b.kind), [
      PrepBlockKind.heading,
      PrepBlockKind.verse,
      PrepBlockKind.verse,
      PrepBlockKind.heading,
      PrepBlockKind.note,
    ]);
    expect(blocks[2].passage, const Passage(43, 10, 11, 11));
    expect(blocks[4].text, 'Zavolat sousedovi');
  });

  appTest('hledání z Bible ve splitu jen v polovině s Biblí', (tester) async {
    await pumpApp(tester, openBible: false);
    container.read(splitViewProvider.notifier).set(true);
    await settle(tester);
    final before = container.read(shellTabProvider);
    await tester.tap(
      find.descendant(
        of: find.byType(ReaderScreen),
        matching: find.byTooltip('Hledat'),
      ),
    );
    await settle(tester);
    // Druhá polovina beze změny, Bible nahrazena hledáním.
    expect(container.read(shellTabProvider), before);
    expect(find.byType(ReaderScreen), findsNothing);
    expect(find.byType(SearchScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Zpět do Bible'));
    await settle(tester);
    expect(find.byType(ReaderScreen), findsOneWidget);
  });

  appTest('tablet: boční lišta při čtení nezmizí', (tester) async {
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await tester.tap(find.text('Bible').first);
    await settle(tester);
    container.read(controlsVisibleProvider.notifier).hide();
    await settle(tester);
    expect(find.text('Zapsat'), findsOneWidget);
  });

  appTest('tablet: příprava se otevře vedle boční lišty', (tester) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2400, 1600);
    await settle(tester);
    container.read(shellTabProvider.notifier).select(AppTab.journal);
    await settle(tester);
    openPreps(tester.element(find.byType(JournalScreen)));
    await settle(tester);
    // Seznam příprav je vedle lišty – lišta zůstala.
    expect(find.byType(PrepListScreen), findsOneWidget);
    expect(find.text('Zapsat'), findsOneWidget);
    // Jiná sekce v liště zavře otevřenou stránku.
    await tester.tap(find.text('Studium').first);
    await settle(tester);
    await tester.tap(find.text('Deník').first);
    await settle(tester);
    expect(find.byType(PrepListScreen), findsNothing);
  });

  appTest('split: výběr knihy jen v polovině s Biblí', (tester) async {
    await pumpApp(tester, openBible: false);
    container.read(splitViewProvider.notifier).set(true);
    await settle(tester);
    await tester.tap(find.text('Studium').last);
    await settle(tester);
    openBookPicker(tester.element(find.byType(ReaderScreen)));
    await settle(tester);
    // Výběr knihy je vidět a Studium vedle taky.
    expect(find.byType(BookPickerScreen), findsOneWidget);
    expect(find.byType(StudyHubScreen), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(BookPickerScreen),
        matching: find.byType(TextField),
      ),
      'J 3',
    );
    await settle(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byType(BookPickerScreen),
            matching: find.textContaining('Jan 3'),
          )
          .first,
    );
    await settle(tester);
    // Výběr se zavřel, Bible je na J 3, Studium vedle zůstalo.
    expect(find.byType(BookPickerScreen), findsNothing);
    expect(find.byType(StudyHubScreen), findsOneWidget);
    final pos = container.read(readingPositionProvider);
    expect((pos.bookId, pos.chapter), (43, 3));
  });

  appTest('ilustrace v textu: zobrazení, zvětšení a vypnutí', (tester) async {
    await pumpApp(tester, at: const VerseRef(1, 1, 1));
    expect(find.byType(IllustrationView), findsOneWidget);
    expect(
      find.text('Na počátku stvořil Bůh nebe a zemi. (1,1)'),
      findsOneWidget,
    );
    await tester.tap(find.byType(IllustrationView));
    await settle(tester);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byType(Dialog));
    await settle(tester);
    container.read(readerSettingsProvider.notifier).setIllustrations(false);
    await settle(tester);
    expect(find.byType(IllustrationView), findsNothing);
  });

  appTest('příprava: založení, bloky, pomocník a prezentace', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Deník'));
    await settle(tester);
    await tester.tap(find.text('Přípravy'));
    await settle(tester);
    expect(find.text('Jak na to'), findsOneWidget);
    await tester.tap(find.text('Nová příprava'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Dobrý pastýř');
    // Hlavní text zapsaný odkazem ve výběru z Bible.
    await tester.tap(find.text('Vybrat z Bible'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'J 3,16');
    await settle(tester);
    await tester.tap(find.text('Přidat Jan 3,16'));
    await settle(tester);
    expect(find.text('Jan 3,16'), findsOneWidget);
    await tester.tap(find.text('Založit'));
    await settle(tester);
    // Editor: název, hlavní text, osnova kázání s místem pro psaní.
    expect(find.text('Dobrý pastýř'), findsOneWidget);
    // Délka: slova vlastního textu, čtené Bible a odhad času.
    expect(find.text('slov čtené Bible'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Úvod'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ReorderableListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Úvod'), findsOneWidget);
    expect(find.text('Čím zaujmout? O čem to dnes bude?'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Čím zaujmout? O čem to dnes bude?'),
      'Kdo z vás někdy pásl ovce?',
    );
    await settle(tester);
    // „Přidat do bodu → Poznámka“ v bodu Úvod vloží poznámku přímo pod něj.
    await tester.tap(find.text('Přidat do bodu').first);
    await settle(tester);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Poznámka'));
    await settle(tester);
    final blocks = container.read(prepProvider).single.blocks;
    expect(blocks[1].body, 'Kdo z vás někdy pásl ovce?');
    expect(blocks[2].kind, PrepBlockKind.note);
    // Další hlavní text: kniha → kapitola → klepnutí na verš.
    await tester.scrollUntilVisible(
      find.text('Další text'),
      -200,
      scrollable: find
          .descendant(
            of: find.byType(ReorderableListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(
      find
          .descendant(
            of: find.byType(ReorderableListView),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 400),
    );
    await settle(tester);
    await tester.tap(find.text('Další text'));
    await settle(tester);
    await tester.tap(find.text('Jan'));
    await settle(tester);
    await tester.tap(find.text('3'));
    await settle(tester);
    await tester.tap(find.textContaining('miloval svět', findRichText: true));
    await tester.tap(
      find.textContaining('aby odsoudil svět', findRichText: true),
    );
    await settle(tester);
    await tester.tap(find.text('Přidat: J 3,16–17'));
    await settle(tester);
    expect(container.read(prepProvider).single.passages, hasLength(2));
    // Pomocník: osnovy a podklady.
    // Na úzkém displeji je Pomocník v nabídce ⋯.
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await settle(tester);
    await tester.tap(find.text('Pomocník'));
    await settle(tester);
    expect(find.text('Hledat'), findsWidgets);
    await tester.tap(find.text('K textu'));
    await settle(tester);
    expect(find.text('OTÁZKY KE KAPITOLE'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await settle(tester);
    // Prezentace.
    await tester.tap(find.byTooltip('Prezentační režim'));
    await settle(tester);
    expect(find.textContaining('1/'), findsOneWidget);
  });

  appTest('obrazovka Dnes: pozdrav, verš dne, pokračování ve čtení', (
    tester,
  ) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16), openBible: false);
    expect(find.text('VERŠ DNE'), findsOneWidget);
    expect(find.text('Pokračovat ve čtení'), findsOneWidget);
    expect(find.text('Jan 3,16'), findsOneWidget);
    expect(find.text('VERŠE PRO TUTO CHVÍLI'), findsOneWidget);

    await tester.ensureVisible(find.text('Jan 3,16'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jan 3,16'));
    await settle(tester);
    expect(find.text('Jan 3'), findsOneWidget, reason: 'otevřela se čtečka');
  });

  appTest('čtečka zobrazí kapitolu, přepne překlad i porovnání', (
    tester,
  ) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    expect(find.text('Jan 3'), findsOneWidget);
    expect(
      find.textContaining('miloval svět', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text('BKR').first);
    await tester.pumpAndSettle();
    expect(find.text('Vybrat překlad'), findsOneWidget);
    await tester.tap(find.text('Český studijní překlad'));
    await settle(tester);
    expect(
      find.textContaining('miluje svět', findRichText: true),
      findsWidgets,
    );

    await tester.tap(find.text('Porovnat dva překlady'));
    await settle(tester);
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);
    expect(find.text('ČSP · BKR'), findsOneWidget);
    expect(
      find.textContaining('miloval svět', findRichText: true),
      findsOneWidget,
    );
  });

  appTest('klepnutí na verš → panel akcí → zvýraznění, záložka, studium', (
    tester,
  ) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));

    await tester.tap(find.textContaining('miloval svět', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('Jan 3,16'), findsOneWidget);
    expect(find.text('Studovat'), findsOneWidget);

    await tester.tap(find.textContaining('neposlal', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('Jan 3,16–17'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Zvýraznit').first);
    await settle(tester);
    expect(container.read(verseSelectionProvider).isEmpty, isTrue);
    final highlights = await tester.runAsync(
      () =>
          container.read(userDataRepositoryProvider).watchAllHighlights().first,
    );
    expect(highlights!.map((h) => h.ref.verse).toSet(), {16, 17});
    expect(highlights.first.color, HighlightColor.yellow);

    // Podržení verše: rychlé akce (záložka, kopírování, sdílení).
    await tester.longPress(
      find.textContaining('miloval svět', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kopírovat'), findsOneWidget);
    await tester.tap(find.text('Záložka'));
    await settle(tester);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);

    // Studium verše bez staženého balíčku nabídne stažení.
    await tester.tap(find.textContaining('miloval svět', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studovat'));
    await settle(tester);
    expect(find.text('Originál'), findsOneWidget);
    expect(find.text('Studijní balíček'), findsOneWidget);
  });

  appTest('sdílení verše: náhled obrázku a volba vzhledu', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    await tester.longPress(
      find.textContaining('miloval svět', findRichText: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sdílet'));
    await settle(tester);
    expect(find.text('Sdílet verš'), findsOneWidget);
    expect(find.byType(VerseCard), findsOneWidget);
    expect(find.text('Jan 3,16'), findsWidgets);
    await tester.tap(find.text('Svítání'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<VerseCard>(find.byType(VerseCard)).style,
      VerseCardStyle.dawn,
    );
  });

  appTest('tablet: boční navigace místo spodní lišty', (tester) async {
    await pumpApp(tester, openBible: false);
    tester.view.physicalSize = const Size(2360, 1640);
    tester.view.devicePixelRatio = 2;
    await settle(tester);
    // Popisky sekcí jsou v boční liště; přechod do Bible funguje.
    await tester.tap(find.text('Bible'));
    await settle(tester);
    expect(find.text('Genesis 1'), findsOneWidget);
    expect(find.byTooltip('Další kapitola'), findsOneWidget);
    await tester.tap(find.byTooltip('Další kapitola'));
    await settle(tester);
    expect(find.text('Genesis 2'), findsOneWidget);
  });

  appTest('verše do situací: výběr situace zobrazí verše', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.scrollUntilVisible(
      find.text('Mám strach'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // Ať není schovaný pod plovoucí navigací.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await settle(tester);
    await tester.tap(find.text('Mám strach'));
    await settle(tester);
    expect(find.text('Mám strach'), findsWidgets, reason: 'nadpis stránky');
    expect(find.textContaining('Strach k životu patří'), findsOneWidget);
    expect(find.text('ZAMYŠLENÍ'), findsOneWidget);
    // Testovací data obsahují Jana 3; ostatní místa jsou prázdná, ale
    // stránka se nesmí rozbít.
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Card), findsWidgets);
    expect(find.text('CO MŮŽU UDĚLAT'), findsOneWidget);
    expect(find.text('Krátká modlitba'), findsOneWidget);
  });

  appTest('Studium: rozcestník a hledání v materiálech', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Studium'));
    await settle(tester);
    expect(find.text('Biblická témata'), findsOneWidget);
    for (final t in [
      'Biblické postavy',
      'Aplikační poznámky',
      'Tabulky a přehledy',
    ]) {
      await scrollStudyTo(tester, t);
      expect(find.text(t), findsOneWidget);
    }
    // Hledání v celé aplikaci je v záložce Hledat.
    await tester.tap(find.text('Hledat').last);
    await settle(tester);
    // Index chytrého hledání se načítá z mnoha souborů – počkat na něj.
    container.read(appSearchIndexProvider);
    for (var i = 0; i < 400; i++) {
      if (container.read(appSearchIndexProvider).hasValue) break;
      await settle(tester);
    }
    expect(container.read(appSearchIndexProvider).hasValue, isTrue);
    await tester.enterText(find.byType(TextField).last, 'david');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('David'), findsWidgets);
    await tester.tap(find.text('David').first);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Silné stránky a úspěchy'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Silné stránky a úspěchy'), findsOneWidget);
  });

  appTest('čtecí karty: nová karta a přepnutí zpět', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    await tester.tap(find.byTooltip('Čtecí karty'));
    await settle(tester);
    await tester.tap(find.text('Jiné místo v Bibli'));
    await settle(tester);
    // Ve výběru knihy zvolit Genesis 1.
    await tester.enterText(find.byType(TextField).first, 'Gn 1');
    await settle(tester);
    await tester.tap(find.textContaining('Přejít na'));
    await settle(tester);
    expect(find.text('Genesis 1'), findsWidgets);
    expect(container.read(readerTabsProvider).tabs, hasLength(2));
    // Lišta karet: návrat na Jana 3.
    await tester.tap(find.text('J 3'));
    await settle(tester);
    expect(container.read(readingPositionProvider).bookId, 43);
  });

  appTest('čtecí karty: stejné místo v jiném překladu', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    expect(container.read(translationControllerProvider).primaryId, 'BKR');
    await tester.tap(find.byTooltip('Čtecí karty'));
    await settle(tester);
    await tester.tap(find.textContaining('Český studijní překlad'));
    await settle(tester);
    expect(container.read(translationControllerProvider).primaryId, 'CSP');
    expect(
      find.textContaining('Neboť tak Bůh miluje svět', findRichText: true),
      findsOneWidget,
    );
    // Karty ukazují i překlad; návrat na BKR jedním klepnutím.
    expect(find.text('J 3 · ČSP'), findsOneWidget);
    await tester.tap(find.text('J 3 · BKR'));
    await settle(tester);
    expect(container.read(translationControllerProvider).primaryId, 'BKR');
    expect(container.read(readingPositionProvider).chapter, 3);
    expect(
      container.read(readerTabsProvider).tabs.map((t) => t.translationId),
      ['BKR', 'CSP'],
    );
  });

  appTest('průvodce aplikací: přehled a přechod do záložky', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.byTooltip('Průvodce aplikací'));
    await settle(tester);
    expect(find.text('Průvodce aplikací'), findsOneWidget);
    // Druhá část = Bible.
    await tester.tap(find.text('Otevřít').at(1));
    await settle(tester);
    expect(find.text('Průvodce aplikací'), findsNothing);
    expect(find.text('Genesis 1'), findsOneWidget);
  });

  appTest('verše nazpaměť: přidání z Bible a procvičení', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    await tester.tap(find.textContaining('miloval svět', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Učit se'));
    await settle(tester);
    expect(container.read(memoryProvider), hasLength(1));
    await tester.tap(find.text('Otevřít'));
    await settle(tester);
    expect(find.text('Verše nazpaměť'), findsOneWidget);
    expect(find.text('Naučeno 0 z 1'), findsOneWidget);
    await tester.tap(find.text('Jan 3,16'));
    await settle(tester);
    expect(find.text('Krok 1 z 5'), findsOneWidget);
    await tester.tap(find.text('Umím'));
    await settle(tester);
    expect(find.text('Krok 2 z 5'), findsOneWidget);
    expect(container.read(memoryProvider).single.level, 1);
  });

  appTest('verše nazpaměť: doporučené verše a opakování', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Verše nazpaměť');
    await tester.tap(find.text('Verše nazpaměť'));
    await settle(tester);
    await tester.tap(find.textContaining(' 23,1'));
    await settle(tester);
    expect(container.read(memoryProvider), hasLength(1));
    await tester.tap(find.text('Opakovat vše (1)'));
    await settle(tester);
    expect(find.text('Zkuste si verš říct zpaměti.'), findsOneWidget);
    await tester.tap(find.text('Ukázat text'));
    await settle(tester);
    await tester.tap(find.text('Umím'));
    await settle(tester);
    expect(find.text('Hotovo! Umíte 1 z 1.'), findsOneWidget);
    expect(container.read(memoryProvider).single.level, 1);
  });

  appTest('studium verše: text ve všech překladech', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    await tester.tap(find.textContaining('miloval svět', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studovat'));
    // Záložka Originál může ukazovat nekonečný indikátor – bez pumpAndSettle.
    await pumpFor(tester);
    await tester.tap(find.text('Překlady'));
    await pumpFor(tester);
    final translations = container.read(translationsProvider);
    expect(translations.length, greaterThan(1));
    for (final t in translations) {
      expect(find.text(t.abbreviation), findsWidgets);
    }
  });

  appTest('studijní kurz: lekce, hotovo a pokračování', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.runAsync(() => container.read(coursesProvider.future));
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await tester.tap(find.text('Jak číst Bibli'));
    await settle(tester);
    await tester.tap(find.text('Knihovna, ne jedna kniha'));
    await settle(tester);
    expect(find.text('LEKCE 1 Z 6'), findsOneWidget);
    expect(find.text('Knihovna, ne jedna kniha'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Hotovo'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Hotovo'));
    await settle(tester);
    expect(find.text('LEKCE 2 Z 6'), findsOneWidget);
    expect(container.read(courseProgressProvider), {'howto:0'});
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    if (find.byType(StudyHubScreen).hitTestable().evaluate().isEmpty) {
      await tester.tap(find.byType(BackButton));
      await settle(tester);
    }
    // Rozečtený kurz se objeví nahoře ve Studiu.
    expect(find.text('POKRAČOVAT LEKCÍ 2'), findsOneWidget);
  });

  appTest('biblická témata: rejstřík a téma s klíčovými místy', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.runAsync(() => container.read(topicsProvider.future));
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Biblická témata');
    await tester.tap(find.text('Biblická témata'));
    await settle(tester);
    expect(find.text('Bůh Stvořitel'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'milost');
    await settle(tester);
    await tester.tap(find.text('Milost'));
    await settle(tester);
    expect(find.text('DO HLOUBKY'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ospravedlněni zdarma, z milosti'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('KLÍČOVÁ MÍSTA'), findsOneWidget);
    expect(find.text('Ospravedlněni zdarma, z milosti'), findsOneWidget);
  });

  appTest('zamyšlení nad kapitolou se uloží do Deníku', (tester) async {
    await pumpApp(tester, at: const VerseRef(43, 3, 16));
    await tester.scrollUntilVisible(
      find.text('Zamyšlení nad kapitolou'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Zamyšlení nad kapitolou'));
    await settle(tester);
    expect(find.text('Zamyšlení: Jan 3'), findsOneWidget);
    expect(find.textContaining('Nikodém'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, 'Boží láska');
    await settle(tester);
    // Odpověď hledat v textu: klepnutí na verš ho připíše k odpovědi.
    await tester.tap(find.text('Hledat odpověď v textu'));
    await settle(tester);
    await tester.tap(find.textContaining('16 Nebo tak', findRichText: true));
    await settle(tester);
    expect(find.text('Boží láska (v. 16) '), findsOneWidget);
    await tester.tap(find.byTooltip('Text kapitoly'));
    await settle(tester);
    await tester.tap(find.text('Další'));
    await settle(tester);
    // Otázka přímo ke kapitole navazuje na předchozí odpověď.
    expect(find.text('Proč Nikodém přichází v noci?'), findsOneWidget);
    expect(find.text('Navazuje na vaši odpověď'), findsOneWidget);
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    final notes = await tester.runAsync(
      () => container.read(userDataRepositoryProvider).watchAllNotes().first,
    );
    expect(notes!.single.body, contains('Boží láska'));
    expect(notes.single.ref, const VerseRef(43, 3, 1));
  });

  appTest('můj pokrok: kalendář, odznaky a knihy', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Deník'));
    await settle(tester);
    await tester.tap(find.text('Můj pokrok'));
    await settle(tester);
    expect(find.text('KALENDÁŘ ČTENÍ'), findsOneWidget);
    final list = find
        .descendant(
          of: find.byType(ProgressScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('První krok'),
      300,
      scrollable: list,
    );
    expect(find.text('První krok'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('BIBLE PO KNIHÁCH'),
      300,
      scrollable: list,
    );
    expect(find.text('Zákon (Tóra)'), findsOneWidget);
  });

  appTest('můj pokrok: ruční označení přečtené knihy', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Deník'));
    await settle(tester);
    await tester.tap(find.text('Můj pokrok'));
    await settle(tester);
    final list = find
        .descendant(
          of: find.byType(ProgressScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(find.text('Gn'), 300, scrollable: list);
    await tester.tap(find.text('Gn'));
    await settle(tester);
    expect(find.text('Přečteno 0 z 2 kapitol'), findsOneWidget);
    await tester.tap(find.text('Celá kniha'));
    await settle(tester);
    expect(find.text('Přečteno 2 z 2 kapitol'), findsOneWidget);
    // Jednu kapitolu zase odškrtnout.
    await tester.tap(find.text('2').last);
    await settle(tester);
    expect(find.text('Přečteno 1 z 2 kapitol'), findsOneWidget);
    expect(container.read(readChaptersProvider).value?[1], {1});
  });

  appTest('výběr knihy: mřížka, hledání a kapitola', (tester) async {
    await pumpApp(tester);
    expect(find.text('Genesis 1'), findsOneWidget);

    await tester.tap(find.text('Genesis 1'));
    await tester.pumpAndSettle();
    expect(find.text('ZÁKON (TÓRA)'), findsOneWidget);
    await tester.tap(find.text('Nový zákon'));
    await tester.pumpAndSettle();
    expect(find.text('EVANGELIA'), findsOneWidget);

    await tester.tap(find.text('Jan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3').last);
    await settle(tester);

    expect(find.text('Jan 3'), findsOneWidget);
    final position = container.read(readingPositionProvider);
    expect((position.bookId, position.chapter), (43, 3));
  });

  appTest('hledání: slovo bez diakritiky i biblický odkaz', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Hledat').last);
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'miloval');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Jan 3,16'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('1 výsledek v 1 knize'), findsOneWidget);
    expect(find.text('Jan 3,16'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      -300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );

    await tester.enterText(find.byType(TextField), 'J 3,17');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await tester.tap(find.text('Přejít na Jan 3,17'));
    await settle(tester);
    expect(find.text('Jan 3'), findsOneWidget);
    expect(container.read(readingPositionProvider), const VerseRef(43, 3, 17));
  });

  appTest('hledání podle myšlenky', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Hledat').last);
    await settle(tester);
    // Delší dotaz nabídne hledání podle myšlenky.
    await tester.enterText(
      find.byType(TextField),
      'Bůh miloval svět i když máme strach',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await tester.tap(find.text('Hledat podle myšlenky'));
    await settle(tester);
    expect(find.text('ROZUMÍM JAKO'), findsOneWidget);
    expect(find.text('Strach'), findsOneWidget);
    expect(find.text('Boží láska'), findsOneWidget);
    expect(find.text('KLÍČOVÁ MÍSTA K TÉMATU'), findsOneWidget);
    expect(
      find.textContaining('miloval svět', findRichText: true),
      findsWidgets,
    );
    // Režim si aplikace pamatuje.
    expect(container.read(appPreferencesProvider).searchByThought, isTrue);
  });

  appTest('přejetí prstem = další kapitola', (tester) async {
    await pumpApp(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
    await settle(tester);
    expect(find.text('Genesis 2'), findsOneWidget);
    expect(container.read(readingPositionProvider), const VerseRef(1, 2));
  });

  appTest('nastavení: sépiový motiv', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.byTooltip('Nastavení'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sépie'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Sépie'))).colorScheme.surface,
      const Color(0xFFF4ECD8),
    );
    await tester.tap(find.text('Obloha'));
    await tester.pumpAndSettle();
    expect(
      container.read(readerSettingsProvider).background,
      AppBackgroundStyle.sky,
    );
  });

  appTest('mapy a deník se otevřou', (tester) async {
    await pumpApp(tester, openBible: false);
    // Načtení mapových dat z assets je skutečné I/O.
    await tester.runAsync(() => container.read(mapDataProvider.future));
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Biblické mapy');
    await tester.tap(find.text('Biblické mapy'));
    await settle(tester);
    expect(find.text('Abrahamova cesta'), findsOneWidget);
    await tester.ensureVisible(find.text('Abrahamova cesta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrahamova cesta'));
    await settle(tester);
    expect(find.textContaining('Z Uru Kaldejských'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('Deník'));
    await settle(tester);
    expect(find.text('Záložky'), findsOneWidget);
  });

  appTest('biblický kvíz: kolo deseti otázek s výsledkem', (tester) async {
    await pumpApp(tester, openBible: false);
    final quiz = (await tester.runAsync(
      () => container.read(quizProvider.future),
    ))!;
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Biblický kvíz');
    await tester.tap(find.text('Biblický kvíz'));
    await settle(tester);
    await tester.tap(find.text('Celá Bible'));
    await settle(tester);

    for (var i = 0; i < quizRoundLength; i++) {
      expect(find.text('Otázka ${i + 1} z $quizRoundLength'), findsOneWidget);
      final q = quiz.$2.firstWhere(
        (q) => find.text(q.question).evaluate().isNotEmpty,
      );
      await tester.tap(find.text(q.correct));
      await settle(tester);
      expect(find.text('Správně!'), findsOneWidget);
      final next = find.text(
        i + 1 < quizRoundLength ? 'Další otázka' : 'Výsledek',
      );
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await settle(tester);
    }
    expect(find.text('10/10'), findsOneWidget);
    expect(find.text('Výborně!'), findsOneWidget);
    expect(container.read(appPreferencesProvider).quizBest['all'], 10);
  });

  appTest('modlitební seznam: přidání a čas modlitby', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Deník'));
    await settle(tester);
    await tester.ensureVisible(find.text('Modlitby'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modlitby'));
    await settle(tester);
    await tester.tap(find.text('Za rodinu'));
    await settle(tester);
    await tester.tap(find.text('Uložit'));
    await settle(tester);
    expect(journalSection(3, 1), findsOneWidget);
    expect(find.text('MODLÍM SE (1)'), findsOneWidget);

    await tester.tap(find.text('Čas modlitby'));
    await settle(tester);
    expect(find.text('1 / 1'), findsOneWidget);
    await tester.tap(find.text('Pomodleno, další'));
    await settle(tester);
    expect(find.text('Amen'), findsOneWidget);
    await tester.tap(find.text('Zavřít'));
    await settle(tester);
    expect(container.read(prayerProvider).single.prayed, 1);
    expect(find.textContaining('pomodleno 1×'), findsOneWidget);
  });

  appTest('deník: hledání podle knihy a textu poznámky', (tester) async {
    await pumpApp(tester, openBible: false);
    final repo = container.read(userDataRepositoryProvider);
    await tester.runAsync(() async {
      await repo.toggleBookmark(const VerseRef(43, 3, 16));
      await repo.toggleBookmark(const VerseRef(1, 1, 1));
      await repo.saveNote(ref: const VerseRef(19, 23, 1), body: 'Pastýř');
    });
    await tester.tap(find.text('Deník'));
    await settle(tester);
    expect(journalSection(0, 2), findsOneWidget);
    await tester.tap(find.byTooltip('Hledat v deníku'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'jan');
    await settle(tester);
    expect(find.text('Jan 3,16'), findsOneWidget);
    expect(find.text('Genesis 1,1'), findsNothing);
    await tester.enterText(find.byType(TextField), 'pastyr');
    await settle(tester);
    expect(find.text('Nic neodpovídá hledání.'), findsOneWidget);
    await tester.tap(find.text('Poznámky'));
    await settle(tester);
    expect(find.text('Pastýř'), findsOneWidget);
  });

  appTest('deník: zamyšlení jako krátké řádky, filtr a řazení podle knih', (
    tester,
  ) async {
    await pumpApp(tester, openBible: false);
    final repo = container.read(userDataRepositoryProvider);
    await tester.runAsync(() async {
      await repo.saveNote(
        ref: const VerseRef(43, 3, 1),
        body: 'Zamyšlení: Jan 3\n\nCo mě oslovilo?\nBoží láska',
      );
      await repo.saveNote(
        ref: const VerseRef(43, 4, 1),
        body: 'Zamyšlení: Jan 4\n\nCo mě oslovilo?\nŽivá voda',
      );
      await repo.saveNote(ref: const VerseRef(19, 23, 1), body: 'Pastýř');
    });
    await tester.tap(find.text('Deník'));
    await settle(tester);
    expect(journalSection(1, 3), findsOneWidget);
    await tester.tap(find.text('Poznámky'));
    await settle(tester);
    expect(find.text('Zamyšlení (2)'), findsOneWidget);
    await tester.tap(find.text('Zamyšlení (2)'));
    await settle(tester);
    expect(find.text('Jan 3'), findsOneWidget);
    expect(find.text('Pastýř'), findsNothing);

    // Podle knih: knihy sbalené, klepnutím se rozbalí.
    await tester.tap(find.byTooltip('Řazení'));
    await settle(tester);
    await tester.tap(find.text('Podle knih'));
    await settle(tester);
    expect(find.text('JAN'), findsOneWidget);
    expect(find.text('Jan 3'), findsNothing);
    await tester.tap(find.text('JAN'));
    await settle(tester);
    expect(find.text('Jan 3'), findsOneWidget);

    // Zamyšlení se otevře k pročtení.
    await tester.tap(find.text('Jan 4'));
    await settle(tester);
    expect(find.text('Co mě oslovilo?'), findsOneWidget);
    expect(find.text('Živá voda'), findsOneWidget);
    expect(find.text('Otevřít kapitolu'), findsOneWidget);
  });

  appTest('církevní rok: kruh, doba, svátky a sezónní plán', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Církevní rok');
    await tester.tap(find.text('Církevní rok'));
    await settle(tester);
    expect(find.textContaining('Církevní rok 20'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Velký pátek'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Velký pátek'));
    await pumpFor(tester);
    expect(find.textContaining('Kristus nesl hřích světa'), findsOneWidget);
  });

  appTest('souvislosti: příběh, nitě a mapa odkazů', (tester) async {
    await pumpApp(tester, openBible: false);
    await tester.tap(find.text('Studium'));
    await settle(tester);
    await scrollStudyTo(tester, 'Souvislosti v Bibli');
    await tester.tap(find.text('Souvislosti v Bibli'));
    await settle(tester);
    await tester.tap(find.text('Příběh'));
    await settle(tester);
    expect(find.text('Stvoření a pád'), findsOneWidget);
    await tester.tap(find.text('Stvoření a pád'));
    await settle(tester);
    expect(find.text('Pád'), findsOneWidget);
    await tester.tapAt(const Offset(200, 60));
    await settle(tester);

    await tester.tap(find.text('Nitě'));
    await settle(tester);
    await tester.tap(find.text('Beránek'));
    await settle(tester);
    expect(find.text('Bůh si vyhlédne beránka'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(find.text('Strom'));
    await settle(tester);
    expect(find.byType(BibleTreeView), findsOneWidget);
    await tester.tap(find.text('Odkazy'));
    await settle(tester);
    expect(
      find.text('Nejsilněji propojené knihy'.toUpperCase()),
      findsOneWidget,
    );
    await tester.tap(find.textContaining(' ↔ ').first);
    await settle(tester);
    expect(find.text('Příklady spojení'.toUpperCase()), findsOneWidget);
  });
}

/// Posune záložku Studium, až je text vidět.
Future<void> scrollStudyTo(WidgetTester tester, String text) async {
  await _scrollStudy(tester, text);
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  // Položka u spodního okraje by byla pod plovoucí navigací.
  if (tester.getCenter(find.text(text)).dy > 650) {
    await tester.drag(
      find
          .descendant(
            of: find.byType(StudyHubScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _scrollStudy(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(
      find.text(text),
      300,
      scrollable: find
          .descendant(
            of: find.byType(StudyHubScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

/// testWidgets, který na konci nechá doběhnout časovače aplikace.
void appTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pump(const Duration(seconds: 30));
  });
}

/// Jako [settle], ale bez čekání na konec všech animací.
Future<void> pumpFor(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Nechá doběhnout dotazy do SQLite (skutečné I/O) a animace.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pumpAndSettle();
  }
}

/// Dlaždice části deníku s daným počtem.
Finder journalSection(int index, int count) => find.descendant(
  of: find.byKey(ValueKey('journal-section-$index')),
  matching: find.text('$count'),
);
