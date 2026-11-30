import 'package:flutter/material.dart';

import '../../../core/widgets/app_sheet.dart';

import 'package:flutter/services.dart';

import '../application/read_aloud_controller.dart';
import '../application/reader_tabs_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../domain/services/citation.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/providers.dart';
import '../../../domain/entities/bible_entities.dart';
import '../../maps/presentation/maps_screen.dart';
import '../../navigation/presentation/book_picker_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../shell/home_shell.dart';
import '../../shell/side_page.dart';
import '../../search/presentation/search_screen.dart';
import '../../study/presentation/book_intro_sheet.dart';
import '../../translations/presentation/library_screen.dart';
import '../../translations/application/translation_controller.dart';
import '../../translations/presentation/translation_selector_sheet.dart';
import '../application/chapter_content_provider.dart';
import '../application/reader_state.dart';
import '../application/reading_position_controller.dart';
import 'chapter_view.dart';
import 'verse_action_panel.dart';

/// Výška horní lišty čtečky (bez bezpečné oblasti).
const readerBarHeight = 56.0;

/// Výška lišty čtecích karet (zobrazí se při více otevřených kartách).
const readerTabsHeight = 44.0;

/// Celková výška horní lišty čtečky.
double readerTopBarHeight(WidgetRef ref) =>
    readerBarHeight +
    (ref.watch(readerTabsProvider.select((s) => s.hasMany))
        ? readerTabsHeight
        : 0);

/// Hlavní obrazovka – čtečka.
///
/// * Kapitoly se listují vodorovným přejetím (PageView).
/// * Focus Mode: lišta se při čtení (posun dolů) schová a při posunu nahoru
///   vrátí.
/// * Klepnutí na verš ho vybere a zobrazí panel akcí (zvýraznit, záložka,
///   poznámka, kopírovat, sdílet).
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(controlsVisibleProvider);
    final hasSelection = ref.watch(
      verseSelectionProvider.select((s) => !s.isEmpty),
    );

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _ChapterPager()),
          // Horní lišta – vyjíždí nahoru při čtení.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              offset: visible || hasSelection
                  ? Offset.zero
                  : const Offset(0, -1),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: const _TopBar(),
            ),
          ),
          // Přehrávač předčítání.
          if (!hasSelection) const _ReadAloudBar(),
          // Panel akcí s vybranými verši.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
              child: hasSelection
                  ? const VerseActionPanel()
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(readingPositionProvider);
    final book = ref.watch(bookByIdProvider(position.bookId));
    final primary = ref.watch(primaryTranslationProvider);
    final secondary = ref.watch(secondaryTranslationProvider);
    final scheme = Theme.of(context).colorScheme;
    final topInset = MediaQuery.paddingOf(context).top;

    final tabs = ref.watch(readerTabsProvider);

    return Material(
      color: scheme.surface.withValues(alpha: 0.97),
      child: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: readerBarHeight,
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  // Název knihy a kapitoly → výběr knihy.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => openBookPicker(context),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.onSurface,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                S.chapterTitle(book.name, position.chapter),
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const Icon(Icons.expand_more, size: 22),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Na tabletu i šipky na kapitoly (na telefonu stačí přejetí).
                  if (isWide(context)) ...[
                    IconButton(
                      tooltip: S.previousChapter,
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => ref
                          .read(readingPositionProvider.notifier)
                          .previousChapter(),
                    ),
                    IconButton(
                      tooltip: S.nextChapter,
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => ref
                          .read(readingPositionProvider.notifier)
                          .nextChapter(),
                    ),
                    const SizedBox(width: 8),
                  ],
                  IconButton(
                    tooltip: S.readerTabs,
                    icon: Badge(
                      isLabelVisible: tabs.hasMany,
                      label: Text('${tabs.tabs.length}'),
                      child: const Icon(Icons.tab_outlined),
                    ),
                    onPressed: () => newReaderTab(context, ref),
                  ),
                  IconButton(
                    tooltip: S.search,
                    icon: const Icon(Icons.search),
                    onPressed: () => openReaderSearch(ref),
                  ),
                  Tooltip(
                    message: S.selectTranslation,
                    child: TextButton(
                      onPressed: () => showTranslationSelector(context),
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(48, 40),
                      ),
                      child: Text(
                        secondary == null
                            ? primary.abbreviation
                            : '${primary.abbreviation} · ${secondary.abbreviation}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<_MenuItem>(
                    tooltip: S.menu,
                    icon: const Icon(Icons.more_vert),
                    onSelected: (item) => switch (item) {
                      _MenuItem.readAloud => _startReadAloud(context, ref),
                      _MenuItem.intro => showBookIntro(
                        context,
                        position.bookId,
                      ),
                      _MenuItem.map => openChapterMap(
                        context,
                        position.bookId,
                        position.chapter,
                      ),
                      _MenuItem.translations => _push(
                        context,
                        const LibraryScreen(),
                      ),
                      _MenuItem.settings => _push(
                        context,
                        const SettingsScreen(),
                      ),
                      _MenuItem.split =>
                        ref.read(splitViewProvider.notifier).toggle(),
                    },
                    itemBuilder: (_) => [
                      for (final (item, icon, label) in const [
                        (
                          _MenuItem.readAloud,
                          Icons.record_voice_over_outlined,
                          S.readAloud,
                        ),
                        (
                          _MenuItem.intro,
                          Icons.auto_stories_outlined,
                          S.bookIntro,
                        ),
                        (_MenuItem.map, Icons.map_outlined, S.chapterPlaces),
                        (_MenuItem.translations, Icons.translate, S.library),
                        (_MenuItem.settings, Icons.tune, S.settings),
                        (
                          _MenuItem.split,
                          Icons.vertical_split_outlined,
                          S.splitMenu,
                        ),
                      ])
                        PopupMenuItem(
                          value: item,
                          child: ListTile(
                            leading: Icon(icon),
                            title: Text(label),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (tabs.hasMany) const _TabStrip(),
          ],
        ),
      ),
    );
  }
}

/// Lišta čtecích karet – rychlé přepínání mezi otevřenými místy.
class _TabStrip extends ConsumerWidget {
  const _TabStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(readerTabsProvider);
    final books = ref.watch(booksProvider);
    final translations = {
      for (final t in ref.watch(translationsProvider)) t.id: t.abbreviation,
    };
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final ctl = ref.read(readerTabsProvider.notifier);
    return SizedBox(
      height: readerTabsHeight,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
        children: [
          for (final (i, t) in state.tabs.indexed)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InputChip(
                selected: i == state.active,
                showCheckmark: false,
                selectedColor: palette.gold.withValues(alpha: 0.22),
                visualDensity: VisualDensity.compact,
                label: Text(
                  state.mixedTranslations
                      ? '${books[t.position.bookId - 1].abbreviation} '
                            '${t.position.chapter} · '
                            '${translations[t.translationId] ?? ''}'
                      : '${books[t.position.bookId - 1].abbreviation} '
                            '${t.position.chapter}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: i == state.active
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                onPressed: () => ctl.select(i),
                onDeleted: () => ctl.close(i),
                deleteButtonTooltipMessage: S.closeTab,
              ),
            ),
          ActionChip(
            visualDensity: VisualDensity.compact,
            avatar: const Icon(Icons.add, size: 18),
            label: const Text(S.newTab),
            onPressed: () => newReaderTab(context, ref),
          ),
        ],
      ),
    );
  }
}

/// Nabídka nové karty: jiné místo v Bibli, nebo totéž místo v jiném
/// překladu (pro porovnání překladů přepínáním karet).
void newReaderTab(BuildContext context, WidgetRef ref) {
  final first = !ref.read(readerTabsProvider).hasMany;
  final translations = ref.read(translationsProvider);
  final current = ref.read(translationControllerProvider).primaryId;
  final position = ref.read(readingPositionProvider);
  final ctl = ref.read(readerTabsProvider.notifier);
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      final theme = Theme.of(sheet);
      final palette = AppPalette.of(sheet);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.newTab, style: theme.textTheme.titleLarge),
              if (first) ...[
                const SizedBox(height: 6),
                Text(
                  S.readerTabsHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _SheetOption(
                icon: Icons.menu_book_outlined,
                title: S.tabOtherPlace,
                subtitle: S.tabOtherPlaceHint,
                onTap: () {
                  Navigator.of(sheet).pop();
                  ctl.open(position);
                  openBookPicker(context);
                },
              ),
              const SizedBox(height: 18),
              Text(S.tabOtherTranslation, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                S.tabOtherTranslationHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in translations)
                    if (t.id != current)
                      ActionChip(
                        avatar: Icon(
                          Icons.translate,
                          size: 18,
                          color: palette.gold,
                        ),
                        label: Text('${t.abbreviation} · ${t.name}'),
                        onPressed: () {
                          Navigator.of(sheet).pop();
                          ctl.open(position, translationId: t.id);
                        },
                      ),
                  // Stažené mohou být jen některé překlady.
                  ActionChip(
                    avatar: const Icon(Icons.download_outlined, size: 18),
                    label: const Text(S.moreTranslations),
                    onPressed: () {
                      Navigator.of(sheet).pop();
                      _push(context, const LibraryScreen());
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: palette.gold),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

enum _MenuItem { readAloud, intro, map, translations, settings, split }

Future<void> _startReadAloud(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(readAloudProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  if (!controller.available) {
    messenger.showSnackBar(
      const SnackBar(content: Text(S.readAloudUnavailable)),
    );
    return;
  }
  if (!controller.hasCzechVoice) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(S.readAloudNoCzechVoice),
        duration: Duration(seconds: 8),
      ),
    );
  }
  // Od verše, který je právě nahoře na obrazovce.
  await controller.start(ref.read(readingPositionProvider));
}

/// Malý přehrávač předčítání nad spodním okrajem.
class _ReadAloudBar extends ConsumerWidget {
  const _ReadAloudBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(readAloudProvider);
    final controlsVisible = ref.watch(controlsVisibleProvider);
    final controller = ref.read(readAloudProvider.notifier);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final current = state.current;
    final book = current == null
        ? null
        : ref.watch(bookByIdProvider(current.bookId));
    // Na telefonu nad plovoucí navigací (je-li vidět).
    final bottom =
        MediaQuery.paddingOf(context).bottom +
        (controlsVisible && !isWide(context) ? 88 : 16);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      left: 16,
      right: 16,
      bottom: state.active ? bottom : -120,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Material(
            color: theme.colorScheme.surfaceContainerLow,
            elevation: 8,
            shadowColor: Colors.black26,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: palette.cardBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  Icon(Icons.graphic_eq, color: palette.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          S.readAloud,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                        Text(
                          current == null || book == null
                              ? '…'
                              : Citation.single(book.name, current),
                          style: theme.textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: controller.cycleRate,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(52, 40),
                    ),
                    child: Text(
                      '${state.rate.toStringAsFixed(1).replaceAll('.', ',')}×',
                    ),
                  ),
                  IconButton(
                    tooltip: state.paused ? S.resume : S.pause,
                    icon: Icon(
                      state.paused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    onPressed: controller.togglePause,
                  ),
                  IconButton(
                    tooltip: S.stop,
                    icon: const Icon(Icons.stop_rounded),
                    onPressed: controller.stop,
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

/// Vodorovné listování kapitolami.
class _ChapterPager extends ConsumerWidget {
  const _ChapterPager();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primaryId = ref.watch(
      translationControllerProvider.select((s) => s.primaryId),
    );
    final chapters = ref.watch(chapterListProvider).value;
    if (chapters == null) {
      return const Center(child: CircularProgressIndicator());
    }
    // Nový překlad může mít jiný seznam kapitol → nový PageView.
    return _Pager(key: ValueKey(primaryId), chapters: chapters);
  }
}

class _Pager extends ConsumerStatefulWidget {
  const _Pager({super.key, required this.chapters});

  final List<VerseRef> chapters;

  @override
  ConsumerState<_Pager> createState() => _PagerState();
}

class _PagerState extends ConsumerState<_Pager> {
  late final PageController _controller;
  late final Map<(int, int), int> _indexOf;

  @override
  void initState() {
    super.initState();
    _indexOf = {
      for (final (i, r) in widget.chapters.indexed) (r.bookId, r.chapter): i,
    };
    _controller = PageController(
      initialPage: _pageFor(ref.read(readingPositionProvider)),
    );
  }

  int _pageFor(VerseRef ref) => _indexOf[(ref.bookId, ref.chapter)] ?? 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    final target = widget.chapters[page];
    final position = ref.read(readingPositionProvider);
    ref.read(verseSelectionProvider.notifier).clear();
    ref.read(controlsVisibleProvider.notifier).show();
    if (position.bookId != target.bookId ||
        position.chapter != target.chapter) {
      // Ruční přechod na jinou kapitolu ukončí předčítání.
      if (ref.read(readAloudProvider).active) {
        ref.read(readAloudProvider.notifier).stop();
      }
      ref.read(readingPositionProvider.notifier).goTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Skok odjinud (výběr knihy, hledání, záložka) → přepnout stránku.
    ref.listen(readingPositionProvider, (previous, next) {
      if (!_controller.hasClients) return;
      final page = _pageFor(next);
      if (page != _controller.page?.round()) _controller.jumpToPage(page);
    });

    // Klávesnice (iPad, počítač): šipky ← → listují kapitolami.
    final position = ref.read(readingPositionProvider.notifier);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            position.previousChapter(),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            position.nextChapter(),
      },
      child: Focus(autofocus: true, child: _pageView()),
    );
  }

  Widget _pageView() {
    return PageView.builder(
      controller: _controller,
      // Předběžně vykreslí sousední kapitoly → plynulé přejetí.
      allowImplicitScrolling: true,
      itemCount: widget.chapters.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, i) {
        final chapter = widget.chapters[i];
        return ChapterView(
          key: ValueKey(chapter),
          bookId: chapter.bookId,
          chapter: chapter.chapter,
        );
      },
    );
  }
}

// --- Navigace na další obrazovky -------------------------------------------

Future<void> openBookPicker(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const BookPickerScreen()));

/// Hledání z Bible. V rozdělené obrazovce se otevře v polovině s Biblí
/// (druhá polovina, např. příprava, zůstane); výsledek vrátí Bibli
/// na nalezené místo.
void openReaderSearch(WidgetRef ref) {
  if (!ref.read(splitViewProvider)) {
    ref.read(shellTabProvider.notifier).select(AppTab.search);
    return;
  }
  openBeside(ref, SidePage('search', (_) => const _SideSearch()));
}

class _SideSearch extends ConsumerWidget {
  const _SideSearch();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Stack(
    children: [
      const SearchScreen(),
      Positioned(
        top: MediaQuery.paddingOf(context).top + 6,
        right: 6,
        child: IconButton.filledTonal(
          tooltip: S.backToBible,
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => ref.read(sidePageProvider.notifier).close(),
        ),
      ),
    ],
  );
}
