import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

import '../../core/l10n/strings_cs.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/readable_width.dart';
import '../../domain/entities/bible_entities.dart';
import '../../domain/services/versification.dart';
import '../journal/presentation/journal_screen.dart';
import '../study/presentation/study_hub_screen.dart';
import '../reader/application/reader_state.dart';
import '../reader/application/reading_position_controller.dart';
import '../reader/presentation/reader_screen.dart';
import '../search/presentation/search_screen.dart';
import '../today/presentation/today_screen.dart';
import '../translations/application/translation_controller.dart';
import '../prep/presentation/prep_screen.dart'
    show PrepEditorScreen, newPrep, prepUndo;
import '../prep/application/prep_controller.dart' show prepProvider;
import '../settings/application/ui_visibility.dart';
import 'quick_access.dart';
import 'side_page.dart';
import 'quick_add.dart';

enum AppTab { today, bible, study, search, journal }

class ShellTabController extends Notifier<AppTab> {
  @override
  AppTab build() =>
      ref.read(appPreferencesProvider).splitView ? AppTab.study : AppTab.today;

  /// V rozdělené obrazovce je Bible vidět stále – vybírá se jen sekce
  /// ve druhém panelu.
  void select(AppTab tab) {
    if (tab == AppTab.bible && ref.read(splitViewProvider)) {
      // Bible patří do vedlejšího panelu.
      ref.read(companionTabProvider.notifier).set(AppTab.bible);
      return;
    }
    state = tab;
  }
}

/// Rozdělená obrazovka: Bible a vedle (na telefonu pod ní) další sekce.
class SplitViewController extends Notifier<bool> {
  @override
  bool build() => ref.read(appPreferencesProvider).splitView;

  void set(bool value) {
    if (value == state) return;
    ref.read(appPreferencesProvider).setSplitView(value);
    state = value;
    final tabs = ref.read(shellTabProvider.notifier);
    if (value && ref.read(shellTabProvider) == AppTab.bible) {
      tabs.select(AppTab.study);
    } else if (!value) {
      tabs.select(AppTab.bible);
    }
  }

  void toggle() => set(!state);
}

final splitViewProvider = NotifierProvider<SplitViewController, bool>(
  SplitViewController.new,
);

/// Co je v rozdělené obrazovce vedle druhého panelu: Bible (výchozí),
/// nebo jiná sekce – třeba deník s poznámkami vedle přípravy kázání.
class CompanionTabController extends Notifier<AppTab> {
  @override
  AppTab build() {
    final name = ref.read(appPreferencesProvider).splitCompanion;
    return AppTab.values.where((t) => t.name == name).firstOrNull ??
        AppTab.bible;
  }

  void set(AppTab tab) {
    if (tab == state) return;
    ref.read(appPreferencesProvider).setSplitCompanion(tab.name);
    state = tab;
  }
}

final companionTabProvider = NotifierProvider<CompanionTabController, AppTab>(
  CompanionTabController.new,
);

final shellTabProvider = NotifierProvider<ShellTabController, AppTab>(
  ShellTabController.new,
);

/// Navigace poloviny s Biblí v rozdělené obrazovce (výběr knihy aj.).
final readerPaneNavigator = GlobalKey<NavigatorState>();

/// Otevře čtečku na daném verši (z hledání, deníku, map, souvislostí…).
///
/// [from] = číslování, ve kterém je [target] zapsaný; výchozí je kanonické
/// (hebrejské – ČEP, B21, ČSP). Čtečka ho převede na číslování hlavního
/// překladu (BKR čísluje např. žalmy jinak).
void openReaderAt(
  BuildContext context,
  WidgetRef ref,
  VerseRef target, {
  VerseScheme from = VerseScheme.hebrew,
}) {
  final primaryId = ref.read(translationControllerProvider).primaryId;
  target = Versification.convert(target, from, schemeOf(primaryId));
  ref.read(readingPositionProvider.notifier).jumpTo(target);
  ref.read(controlsVisibleProvider.notifier).show();
  if (ref.read(splitViewProvider)) {
    ref.read(sidePageProvider.notifier).close();
    ref.read(companionTabProvider.notifier).set(AppTab.bible);
    // Bible je vidět vedle – stránka ve druhém panelu zůstane otevřená,
    // zavřou se jen vyskakovací okna a listy (a v polovině s Biblí např.
    // výběr knihy).
    Navigator.of(context).popUntil((route) => route is! PopupRoute);
    readerPaneNavigator.currentState?.popUntil((r) => r.isFirst);
    return;
  }
  ref.read(shellTabProvider.notifier).select(AppTab.bible);
  Navigator.of(context).popUntil((route) => route.isFirst);
}

/// Hlavní obrazovka: pět sekcí a plovoucí navigace dole.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Sekce se sestaví až při první návštěvě (pak zůstávají v paměti).
  final _visited = <AppTab>{};

  /// Navigace druhého panelu rozdělené obrazovky (stránky ze Studia se
  /// otevírají v něm, Bible zůstává vedle).
  final _paneNavigator = GlobalKey<NavigatorState>();

  /// Na tabletu bez rozdělení: stránky (příprava, Studium…) se otevírají
  /// v obsahové části vedle boční lišty, ne přes celou obrazovku.
  final _mainNavigator = GlobalKey<NavigatorState>();
  late double _ratio = ref.read(appPreferencesProvider).splitRatio;

  /// Panely rozdělené obrazovky prohozené (dvojklikem na předěl).
  late bool _swapped = ref.read(appPreferencesProvider).splitSwapped;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// Klávesové zkratky (počítač, tablet s klávesnicí): Ctrl/⌘ + klávesa.
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || !mounted) return false;
    final keys = HardwareKeyboard.instance;
    if (!(keys.isControlPressed || keys.isMetaPressed) || keys.isAltPressed) {
      return false;
    }
    // Ne v otevřeném okně (dialog, list) – tam mají klávesy svůj význam.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null && ModalRoute.of(focused) is PopupRoute) return false;
    final k = e.logicalKey;
    void tab(AppTab t) => _select(t);
    // Zpět / Znovu v přípravě (v textovém poli má svoje Zpět pole samo).
    if ((k == LogicalKeyboardKey.keyZ || k == LogicalKeyboardKey.keyY) &&
        focused?.findAncestorStateOfType<EditableTextState>() == null) {
      final prepId = ref.read(activePrepProvider);
      if (prepId == null) return false;
      prepUndo(
        prepId,
        ref.read(prepProvider.notifier),
        redo: k == LogicalKeyboardKey.keyY || keys.isShiftPressed,
      );
      return true;
    }
    if (k == LogicalKeyboardKey.keyK || k == LogicalKeyboardKey.keyF) {
      tab(AppTab.search);
    } else if (k == LogicalKeyboardKey.keyJ) {
      showQuickAdd(context);
    } else if (k == LogicalKeyboardKey.keyN && !keys.isShiftPressed) {
      newPrep(context, ref);
    } else if (k == LogicalKeyboardKey.backslash) {
      ref.read(splitViewProvider.notifier).toggle();
    } else if (k == LogicalKeyboardKey.slash) {
      showShortcutsHelp(context);
    } else if (_digitTabs[k] case final t?
        when !ref.read(hiddenPartsProvider).contains('tab.${t.name}')) {
      tab(t);
    } else {
      return false;
    }
    return true;
  }

  static final _digitTabs = {
    LogicalKeyboardKey.digit1: AppTab.today,
    LogicalKeyboardKey.digit2: AppTab.bible,
    LogicalKeyboardKey.digit3: AppTab.study,
    LogicalKeyboardKey.digit4: AppTab.search,
    LogicalKeyboardKey.digit5: AppTab.journal,
  };

  /// Obnoví uložené rozložení (z obrazovky Dnes).
  void _applyWorkspace(Workspace w) {
    final prefs = ref.read(appPreferencesProvider);
    _paneNavigator.currentState?.popUntil((r) => r.isFirst);
    _mainNavigator.currentState?.popUntil((r) => r.isFirst);
    Navigator.of(context).popUntil((r) => r.isFirst);
    ref.read(splitViewProvider.notifier).set(w.split);
    setState(() {
      _ratio = w.ratio;
      _swapped = w.swapped;
    });
    prefs
      ..setSplitRatio(w.ratio)
      ..setSplitSwapped(w.swapped);
    ref.read(companionTabProvider.notifier).set(w.companion);
    if (!(w.split && w.tab == AppTab.bible)) {
      ref.read(shellTabProvider.notifier).select(w.tab);
    }
    final prepId = w.prepId;
    if (prepId == null ||
        ref.read(prepProvider.notifier).byId(prepId) == null) {
      return;
    }
    // Až bude panel (po zapnutí rozdělení) sestavený.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = w.split
          ? _paneNavigator.currentState
          : (_mainNavigator.currentState ?? Navigator.of(context));
      navigator?.push(
        MaterialPageRoute<void>(
          builder: (_) => PrepEditorScreen(prepId: prepId),
        ),
      );
    });
  }

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.today => const ReadableWidth(maxWidth: 1240, child: TodayScreen()),
    AppTab.bible => const ReaderScreen(),
    AppTab.study => const StudyHubScreen(),
    AppTab.search => const ReadableWidth(maxWidth: 960, child: SearchScreen()),
    AppTab.journal => const ReadableWidth(
      maxWidth: 960,
      child: JournalScreen(),
    ),
  };

  void _select(AppTab t) {
    HapticFeedback.selectionClick();
    if (ref.read(splitViewProvider)) {
      if (t == AppTab.bible) {
        // „Bible“ v rozdělené obrazovce: vedle je jiná sekce → ukázat
        // vedle Bibli; jinak Bible přes celou obrazovku.
        final companion = ref.read(companionTabProvider.notifier);
        if (ref.read(companionTabProvider) != AppTab.bible) {
          companion.set(AppTab.bible);
        } else {
          ref.read(splitViewProvider.notifier).set(false);
        }
        return;
      }
      _paneNavigator.currentState?.popUntil((r) => r.isFirst);
    } else {
      // Jiná sekce = zavřít stránky otevřené v obsahu (tablet).
      _mainNavigator.currentState?.popUntil((r) => r.isFirst);
    }
    if (t == AppTab.bible) {
      ref.read(controlsVisibleProvider.notifier).show();
    }
    ref.read(shellTabProvider.notifier).select(t);
  }

  /// Všechny sekce v navigaci obsahové části (tablet bez rozdělení).
  Widget _mainContent() => NavigatorPopHandler(
    onPopWithResult: (_) => _mainNavigator.currentState?.maybePop(),
    child: HeroControllerScope.none(
      child: Navigator(
        key: _mainNavigator,
        onGenerateRoute: (_) => PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => Consumer(
            builder: (context, ref, _) {
              final tab = ref.watch(shellTabProvider);
              return Stack(
                children: [
                  for (final t in AppTab.values)
                    if (_visited.contains(t))
                      Offstage(
                        offstage: t != tab,
                        child: TickerMode(enabled: t == tab, child: _page(t)),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  /// Stránky sekcí kromě Bible (druhý panel rozdělené obrazovky).
  Widget _panePages() => Consumer(
    builder: (context, ref, _) {
      final tab = ref.watch(shellTabProvider);
      return Stack(
        children: [
          for (final t in AppTab.values)
            if (t != AppTab.bible && _visited.contains(t))
              Offstage(
                offstage: t != tab,
                child: TickerMode(enabled: t == tab, child: _page(t)),
              ),
        ],
      );
    },
  );

  /// Panel s vlastními rozměry: obrazovky v něm se chovají jako na
  /// displeji velikosti panelu (telefon vs. tablet).
  Widget _pane(
    BuildContext context,
    Size size, {
    required Widget child,
    bool removeTop = false,
    bool removeBottom = false,
    bool removeLeft = false,
    bool removeRight = false,
  }) {
    final mq = MediaQuery.of(context);
    EdgeInsets cut(EdgeInsets e) => e.copyWith(
      top: removeTop ? 0 : null,
      bottom: removeBottom ? 0 : null,
      left: removeLeft ? 0 : null,
      right: removeRight ? 0 : null,
    );
    return SizedBox.fromSize(
      size: size,
      child: MediaQuery(
        data: mq.copyWith(
          size: size,
          padding: cut(mq.padding),
          viewPadding: cut(mq.viewPadding),
        ),
        child: ClipRect(child: child),
      ),
    );
  }

  Widget _splitBody(
    BuildContext context, {
    required bool sideBySide,
    required AppTab companion,
  }) {
    // Vedlejší panel: Bible, nebo jiná sekce s vlastní navigací (stránky
    // z ní se otevírají v něm).
    final sidePage = ref.watch(sidePageProvider);
    final side = sidePage != null
        ? HeroControllerScope.none(
            child: Navigator(
              key: ValueKey('side-${sidePage.key}'),
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (context, _, _) => sidePage.builder(context),
              ),
            ),
          )
        : companion == AppTab.bible
        // Vlastní navigace: výběr knihy a další stránky z Bible se otevřou
        // jen v její polovině, ne přes celou obrazovku.
        ? HeroControllerScope.none(
            child: Navigator(
              key: readerPaneNavigator,
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => const ReaderScreen(),
              ),
            ),
          )
        : HeroControllerScope.none(
            child: Navigator(
              key: ValueKey('companion-${companion.name}'),
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => _page(companion),
              ),
            ),
          );
    return LayoutBuilder(
      builder: (context, c) {
        const handle = 28.0;
        final total = sideBySide ? c.maxWidth : c.maxHeight;
        final first = ((total - handle) * _ratio).roundToDouble();
        final second = total - handle - first;
        // Na tabletu je druhý panel vlevo (u boční navigace) a Bible
        // vpravo, na telefonu Bible nahoře. Dvojklik na předěl panely
        // prohodí ([_swapped]); každý panel si přitom nechá svou velikost.
        final swapped = _swapped;
        // Vedlejší panel (Bible) vpravo/nahoře, nebo po prohození vlevo/dole.
        final sideEnd = sideBySide != swapped;
        final reader = _pane(
          context,
          sideBySide ? Size(first, c.maxHeight) : Size(c.maxWidth, first),
          removeLeft: sideBySide && !swapped,
          removeRight: sideBySide && swapped,
          removeTop: !sideBySide && swapped,
          removeBottom: !sideBySide && !swapped,
          child: KeyedSubtree(key: const ValueKey('side'), child: side),
        );
        final pane = _pane(
          context,
          sideBySide ? Size(second, c.maxHeight) : Size(c.maxWidth, second),
          removeRight: sideBySide && !swapped,
          removeLeft: sideBySide && swapped,
          removeTop: !sideBySide && !swapped,
          removeBottom: !sideBySide && swapped,
          child: HeroControllerScope.none(
            child: Navigator(
              key: _paneNavigator,
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => _panePages(),
              ),
            ),
          ),
        );
        final divider = _SplitHandle(
          vertical: sideBySide,
          onDrag: (delta) => setState(() {
            // Leží-li vedlejší panel vpravo, tažení doleva ho zvětší.
            final d = sideEnd ? -delta : delta;
            _ratio = (_ratio + d / (total - handle)).clamp(0.3, 0.7);
          }),
          onDragEnd: () =>
              ref.read(appPreferencesProvider).setSplitRatio(_ratio),
          onClose: () => ref.read(splitViewProvider.notifier).set(false),
          onSwap: () {
            HapticFeedback.selectionClick();
            setState(() => _swapped = !_swapped);
            ref.read(appPreferencesProvider).setSplitSwapped(_swapped);
          },
          companion: companion,
          onChoose: (t) {
            ref.read(sidePageProvider.notifier).close();
            ref.read(companionTabProvider.notifier).set(t);
          },
          onSaveLayout: () => saveCurrentWorkspace(context, ref),
        );
        final ends = sideEnd ? [pane, reader] : [reader, pane];
        final children = [ends[0], divider, ends[1]];
        return sideBySide
            ? Row(children: children)
            : Column(children: children);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(shellTabProvider);
    final split = ref.watch(splitViewProvider);
    final companion = ref.watch(companionTabProvider);
    final hidden = ref.watch(hiddenPartsProvider);
    // Skrytá sekce nemůže zůstat otevřená → Bible.
    if (hidden.contains('tab.${tab.name}')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final next = AppTab.values
            .where(
              (t) => t != AppTab.bible && !hidden.contains('tab.${t.name}'),
            )
            .firstOrNull;
        if (split && next != null) {
          ref.read(shellTabProvider.notifier).select(next);
        } else {
          ref.read(splitViewProvider.notifier).set(false);
          ref.read(shellTabProvider.notifier).select(AppTab.bible);
        }
      });
    }
    ref.listen(workspaceRequestProvider, (_, w) {
      if (w == null) return;
      ref.read(workspaceRequestProvider.notifier).done();
      _applyWorkspace(w);
    });
    _visited.add(tab);
    if (split) _visited.add(AppTab.bible);
    final controlsVisible = ref.watch(controlsVisibleProvider);
    final hasSelection = ref.watch(
      verseSelectionProvider.select((s) => !s.isEmpty),
    );
    final hideNav =
        !split && tab == AppTab.bible && (!controlsVisible || hasSelection);
    final pages = Stack(
      children: [
        for (final t in AppTab.values)
          if (_visited.contains(t))
            Offstage(
              offstage: t != tab,
              child: TickerMode(enabled: t == tab, child: _page(t)),
            ),
      ],
    );

    // Tablet / telefon na šířku: navigace v boční liště.
    if (isWide(context)) {
      // Na tabletu zůstává lišta vždy (je úzká a schovávání působilo jako
      // chyba); schovává se jen na telefonu na šířku, kde je místa málo.
      final hideRail =
          !split &&
          tab == AppTab.bible &&
          !controlsVisible &&
          isCompactHeight(context);
      return Scaffold(
        body: Row(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerLeft,
              child: hideRail
                  ? const SizedBox(height: double.infinity)
                  : _SideRail(
                      hidden: hidden,
                      current: tab,
                      split: split,
                      companion: companion,
                      onSelect: _select,
                      onToggleSplit: ref
                          .read(splitViewProvider.notifier)
                          .toggle,
                      onChooseCompanion: (t) {
                        ref.read(sidePageProvider.notifier).close();
                        ref.read(companionTabProvider.notifier).set(t);
                      },
                      onSaveLayout: () => saveCurrentWorkspace(context, ref),
                    ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeLeft: !hideRail,
                child: split
                    ? Builder(
                        builder: (context) => _splitBody(
                          context,
                          sideBySide: true,
                          companion: companion,
                        ),
                      )
                    : _mainContent(),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: split
                ? Padding(
                    // Místo pro plovoucí navigaci pod druhým panelem.
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 62,
                    ),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: Builder(
                        builder: (context) => _splitBody(
                          context,
                          sideBySide: false,
                          companion: companion,
                        ),
                      ),
                    ),
                  )
                : pages,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              offset: hideNav ? const Offset(0, 1.4) : Offset.zero,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: _NavBar(
                hidden: hidden,
                current: tab,
                split: split,
                companion: companion,
                onSelect: _select,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _navItems = [
  (AppTab.today, Icons.wb_sunny_outlined, Icons.wb_sunny, S.tabToday),
  (AppTab.bible, Icons.menu_book_outlined, Icons.menu_book, S.tabBible),
  (AppTab.study, Icons.school_outlined, Icons.school, S.tabStudy),
  (AppTab.search, Icons.search, Icons.search, S.tabSearch),
  (AppTab.journal, Icons.bookmarks_outlined, Icons.bookmarks, S.tabJournal),
];

/// Boční navigace pro široký displej.
class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.hidden,
    required this.current,
    required this.split,
    required this.companion,
    required this.onSelect,
    required this.onToggleSplit,
    required this.onChooseCompanion,
    required this.onSaveLayout,
  });

  /// Skryté sekce (Nastavení → Co zobrazovat).
  final Set<String> hidden;
  final AppTab current;
  final bool split;
  final AppTab companion;
  final ValueChanged<AppTab> onChooseCompanion;
  final VoidCallback onSaveLayout;
  final ValueChanged<AppTab> onSelect;
  final VoidCallback onToggleSplit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final insets = MediaQuery.paddingOf(context);
    return Container(
      width: 88 + insets.left,
      padding: EdgeInsets.only(
        left: insets.left,
        top: insets.top + 16,
        bottom: insets.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow.withValues(alpha: 0.72),
        border: Border(right: BorderSide(color: palette.cardBorder)),
      ),
      // Na nižší obrazovce (tablet na šířku) se lišta dá posouvat.
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [palette.heroStart, palette.heroEnd],
                      ),
                    ),
                    child: Icon(
                      Icons.auto_stories,
                      color: palette.onHero,
                      size: 22,
                    ),
                  ),
                  // Rychle zapsat (poznámka, modlitba, nápad, záložka).
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      height: 62,
                      child: _NavItem(
                        icon: Icons.add_circle_outline,
                        label: S.quickAddShort,
                        selected: false,
                        onTap: () => showQuickAdd(context),
                      ),
                    ),
                  ),
                  for (final (tab, icon, activeIcon, label) in _navItems)
                    if (!hidden.contains('tab.${tab.name}'))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: SizedBox(
                          height: 62,
                          child: _NavItem(
                            icon: tab == current ? activeIcon : icon,
                            label: label,
                            selected:
                                tab == current || (split && tab == companion),
                            onTap: () => onSelect(tab),
                          ),
                        ),
                      ),
                  const Spacer(),
                  // V rozdělené obrazovce: co je vedle (velké, dobře trefitelné).
                  if (split)
                    SizedBox(
                      height: 62,
                      child: PopupMenuButton<Object>(
                        tooltip: S.splitCompanion,
                        padding: EdgeInsets.zero,
                        onSelected: (v) =>
                            v is AppTab ? onChooseCompanion(v) : onSaveLayout(),
                        itemBuilder: (context) =>
                            _companionMenu(context, companion),
                        child: IgnorePointer(
                          child: _NavItem(
                            icon: Icons.swap_horiz,
                            label: S.splitCompanionShort,
                            selected: false,
                            onTap: () {},
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 62,
                    child: _NavItem(
                      icon: split
                          ? Icons.fullscreen
                          : Icons.vertical_split_outlined,
                      label: split ? S.splitOff : S.splitOn,
                      selected: false,
                      onTap: onToggleSplit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.hidden,
    required this.current,
    required this.onSelect,
    this.split = false,
    this.companion = AppTab.bible,
  });

  final Set<String> hidden;
  final AppTab current;
  final bool split;
  final AppTab companion;
  final ValueChanged<AppTab> onSelect;

  static const _items = _navItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        bottom > 0 ? bottom : (split ? 6 : 12),
      ),
      // Bez rozmazání pozadí (BackdropFilter) – to se přepočítávalo
      // v každém snímku při posouvání a na telefonech aplikaci brzdilo.
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Container(
            height: split ? 52 : 64,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow.withValues(
                alpha: 0.97,
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Row(
              children: [
                for (final (tab, icon, activeIcon, label) in _items)
                  if (!hidden.contains('tab.${tab.name}'))
                    Expanded(
                      child: _NavItem(
                        icon: tab == current ? activeIcon : icon,
                        label: label,
                        selected: tab == current || (split && tab == companion),
                        onTap: () => onSelect(tab),
                      ),
                    ),
                // Rychle zapsat – užší tlačítko na konci lišty.
                SizedBox(
                  width: 52,
                  child: IconButton(
                    tooltip: S.quickAdd,
                    onPressed: () => showQuickAdd(context),
                    icon: Icon(Icons.add_circle, size: 30, color: palette.gold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final color = selected ? theme.colorScheme.primary : palette.muted;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? palette.gold.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Předěl rozdělené obrazovky: tažením se mění poměr, křížek rozdělení
/// zruší.
class _SplitHandle extends StatelessWidget {
  const _SplitHandle({
    required this.vertical,
    required this.onDrag,
    required this.onDragEnd,
    required this.onClose,
    required this.onSwap,
    required this.companion,
    required this.onChoose,
    required this.onSaveLayout,
  });

  final VoidCallback onSaveLayout;

  /// Dvojklik na předěl: prohodit panely.
  final VoidCallback onSwap;

  /// Co je vedle (Bible nebo jiná sekce) a jeho změna.
  final AppTab companion;
  final ValueChanged<AppTab> onChoose;

  /// Svislý předěl (panely vedle sebe).
  final bool vertical;
  final ValueChanged<double> onDrag;
  final VoidCallback onDragEnd;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final grip = Container(
      width: vertical ? 4 : 44,
      height: vertical ? 44 : 4,
      decoration: BoxDecoration(
        color: palette.muted.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return MouseRegion(
      cursor: vertical
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: onSwap,
        onHorizontalDragUpdate: vertical ? (d) => onDrag(d.delta.dx) : null,
        onHorizontalDragEnd: vertical ? (_) => onDragEnd() : null,
        onVerticalDragUpdate: vertical ? null : (d) => onDrag(d.delta.dy),
        onVerticalDragEnd: vertical ? null : (_) => onDragEnd(),
        child: Container(
          width: vertical ? 28 : double.infinity,
          height: vertical ? double.infinity : 28,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            border: vertical
                ? Border.symmetric(
                    vertical: BorderSide(color: palette.cardBorder),
                  )
                : Border.symmetric(
                    horizontal: BorderSide(color: palette.cardBorder),
                  ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              grip,
              // Výběr, co je vedle: Bible, deník, hledání…
              // Výběr, co je vedle – na opačném konci než křížek.
              Positioned(
                left: vertical ? null : 16,
                bottom: vertical ? 16 : null,
                child: _CompanionButton(
                  current: companion,
                  onChoose: onChoose,
                  onSaveLayout: onSaveLayout,
                  vertical: vertical,
                ),
              ),
              // Křížek na konci předělu – mimo text obou panelů.
              Positioned(
                right: vertical ? null : 12,
                top: vertical ? 12 : null,
                child: Material(
                  color: theme.colorScheme.surfaceContainerHigh,
                  shape: CircleBorder(
                    side: BorderSide(color: palette.cardBorder),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onClose,
                    child: Tooltip(
                      message: S.splitOff,
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: Icon(
                          Icons.close,
                          size: 13,
                          color: palette.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Položka nabídky „Uložit rozložení“.
const _saveLayout = 'save-layout';

/// Nabídka „Co je vedle“ (+ uložení rozložení).
List<PopupMenuEntry<Object>> _companionMenu(
  BuildContext context,
  AppTab current,
) => [
  PopupMenuItem(
    enabled: false,
    height: 32,
    child: Text(
      S.splitCompanion,
      style: Theme.of(context).textTheme.labelMedium,
    ),
  ),
  for (final (tab, icon, _, label) in _navItems)
    CheckedPopupMenuItem(
      value: tab,
      checked: tab == current,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    ),
  const PopupMenuDivider(),
  const PopupMenuItem(
    value: _saveLayout,
    child: Row(
      children: [
        Icon(Icons.bookmark_add_outlined, size: 20),
        SizedBox(width: 12),
        Text(S.workspaceSave),
      ],
    ),
  ),
];

/// Tlačítko na předělu: co ukázat ve vedlejším panelu (ikona sekce
/// a šipky „vyměnit“).
class _CompanionButton extends StatelessWidget {
  const _CompanionButton({
    required this.current,
    required this.onChoose,
    required this.onSaveLayout,
    required this.vertical,
  });

  final AppTab current;
  final ValueChanged<AppTab> onChoose;
  final VoidCallback onSaveLayout;

  /// Svislý předěl – ikony pod sebou.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final item = _navItems.firstWhere((i) => i.$1 == current);
    final icons = [
      Icon(item.$2, size: 18, color: palette.gold),
      Icon(
        vertical ? Icons.swap_vert : Icons.swap_horiz,
        size: 16,
        color: palette.gold,
      ),
    ];
    return PopupMenuButton<Object>(
      tooltip: S.splitCompanion,
      padding: EdgeInsets.zero,
      onSelected: (v) => v is AppTab ? onChoose(v) : onSaveLayout(),
      itemBuilder: (context) => _companionMenu(context, current),
      child: Container(
        width: vertical ? 26 : 56,
        height: vertical ? 56 : 26,
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            palette.gold.withValues(alpha: 0.18),
            Theme.of(context).colorScheme.surfaceContainerLow,
          ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: palette.gold),
        ),
        child: vertical
            ? Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: icons,
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: icons,
              ),
      ),
    );
  }
}

/// Přehled klávesových zkratek (Ctrl+/).
Future<void> showShortcutsHelp(BuildContext context) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    title: const Text(S.shortcuts),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (keys, what) in S.shortcutList)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      keys,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(child: Text(what)),
                ],
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(c).pop(),
        child: const Text(S.close),
      ),
    ],
  ),
);
