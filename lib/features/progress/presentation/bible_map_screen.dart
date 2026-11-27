import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/pill_switch.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../domain/entities/bible_entities.dart';
import '../../../domain/entities/user_entities.dart';
import '../../../domain/services/bible_content.dart';
import '../../prep/application/prep_controller.dart';
import '../../shell/home_shell.dart';
import '../../today/application/today_providers.dart';
import '../../translations/application/translation_controller.dart';

/// Co mapa ukazuje.
enum BibleMapLayer { reading, marks, preaching }

/// Kapitoly knih v jedné vrstvě: kniha → kapitola → hodnota (čtení:
/// 1 = přečteno; poznámky: počet; kázání: 1 = připraveno, 2 = kázáno).
typedef ChapterValues = Map<int, Map<int, int>>;

final _notesProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(userDataRepositoryProvider).watchAllNotes(),
);
final _highlightsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(userDataRepositoryProvider).watchAllHighlights(),
);
final _bookmarksProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(userDataRepositoryProvider).watchAllBookmarks(),
);

/// Hodnoty kapitol pro vrstvu mapy.
final bibleMapValuesProvider = Provider.autoDispose
    .family<ChapterValues, BibleMapLayer>((ref, layer) {
      final out = <int, Map<int, int>>{};
      void add(int book, int chapter, int v, {bool max = false}) {
        final m = out[book] ??= {};
        m[chapter] = max ? math.max(m[chapter] ?? 0, v) : (m[chapter] ?? 0) + v;
      }

      switch (layer) {
        case BibleMapLayer.reading:
          final read = ref.watch(readChaptersProvider).value ?? const {};
          for (final MapEntry(key: b, value: cs) in read.entries) {
            for (final c in cs) {
              add(b, c, 1, max: true);
            }
          }
        case BibleMapLayer.marks:
          for (final n in ref.watch(_notesProvider).value ?? const <Note>[]) {
            add(n.ref.bookId, n.ref.chapter, 1);
          }
          for (final h
              in ref.watch(_highlightsProvider).value ?? const <Highlight>[]) {
            add(h.ref.bookId, h.ref.chapter, 1);
          }
          for (final b
              in ref.watch(_bookmarksProvider).value ?? const <Bookmark>[]) {
            add(b.ref.bookId, b.ref.chapter, 1);
          }
        case BibleMapLayer.preaching:
          for (final p in ref.watch(prepProvider)) {
            final v = p.preached.isEmpty ? 1 : 2;
            for (final x in [
              ...p.passages,
              for (final b in p.blocks) ?b.passage,
            ]) {
              for (var c = x.chapter; c <= x.endChapter; c++) {
                add(x.bookId, c, v, max: true);
              }
            }
          }
      }
      return out;
    });

void openBibleMap(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BibleMapScreen()));

/// Mapa celé Bible: 66 knih jako dlaždice, zbarvené podle toho, co jste
/// četli, kde máte poznámky a zvýraznění, nebo o čem jste kázali.
class BibleMapScreen extends ConsumerStatefulWidget {
  const BibleMapScreen({super.key});

  @override
  ConsumerState<BibleMapScreen> createState() => _BibleMapScreenState();
}

class _BibleMapScreenState extends ConsumerState<BibleMapScreen> {
  var _layer = BibleMapLayer.reading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final books = ref.watch(booksProvider);
    final tid = ref.watch(primaryTranslationProvider).id;
    final counts = ref.watch(chapterCountsProvider(tid)).value ?? const {};
    final values = ref.watch(bibleMapValuesProvider(_layer));
    // Poznámky: síla barvy podle hustoty (vůči nejvíc označené knize).
    double densest = 1;
    if (_layer == BibleMapLayer.marks) {
      for (final MapEntry(key: b, value: m) in values.entries) {
        final per = m.values.fold(0, (a, c) => a + c) / (counts[b] ?? 1);
        densest = math.max(densest, per);
      }
    }
    double fraction(int book) {
      final total = counts[book] ?? 0;
      final m = values[book];
      if (total == 0 || m == null) return 0;
      return switch (_layer) {
        BibleMapLayer.marks =>
          (m.values.fold(0, (a, c) => a + c) / total / densest).clamp(0, 1),
        _ => (m.length / total).clamp(0, 1),
      };
    }

    final covered = values.values.fold(0, (a, m) => a + m.length);
    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(title: const Text(S.bibleMap)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            PillSwitch<BibleMapLayer>(
              options: const [
                PillOption(BibleMapLayer.reading, S.bibleMapReading),
                PillOption(BibleMapLayer.marks, S.bibleMapMarks),
                PillOption(BibleMapLayer.preaching, S.bibleMapPreaching),
              ],
              value: _layer,
              onChanged: (v) => setState(() => _layer = v),
            ),
            const SizedBox(height: 8),
            Text(
              switch (_layer) {
                BibleMapLayer.reading => S.bibleMapReadingHint(covered),
                BibleMapLayer.marks => S.bibleMapMarksHint(covered),
                BibleMapLayer.preaching => S.bibleMapPreachingHint(covered),
              },
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            for (final cat in bookCategories) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
                child: Text(
                  cat.name.toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Color(cat.color),
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var b = cat.first; b <= cat.last; b++)
                    if (b <= books.length)
                      _BookTile(
                        label: books[b - 1].abbreviation,
                        name: books[b - 1].name,
                        color: Color(cat.color),
                        fraction: fraction(b),
                        onTap: () => _showBook(
                          context,
                          b,
                          books[b - 1].name,
                          counts[b] ?? 0,
                          Color(cat.color),
                        ),
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showBook(
    BuildContext context,
    int book,
    String name,
    int chapters,
    Color color,
  ) => showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => Consumer(
      builder: (sheet, ref, _) {
        final m = ref.watch(bibleMapValuesProvider(_layer))[book] ?? const {};
        final most = m.values.fold(1, math.max);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(sheet).textTheme.titleLarge),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (var c = 1; c <= chapters; c++)
                          _ChapterTile(
                            chapter: c,
                            color: color,
                            strength: switch (_layer) {
                              BibleMapLayer.marks => (m[c] ?? 0) / most,
                              BibleMapLayer.preaching => (m[c] ?? 0) / 2,
                              BibleMapLayer.reading => (m[c] ?? 0).toDouble(),
                            },
                            onTap: () {
                              Navigator.of(sheet).pop();
                              openReaderAt(context, ref, VerseRef(book, c, 1));
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  S.bibleMapTapChapter,
                  style: Theme.of(sheet).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.label,
    required this.name,
    required this.color,
    required this.fraction,
    required this.onTap,
  });

  final String label;
  final String name;
  final Color color;
  final double fraction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 52,
          height: 52,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withValues(alpha: 0.08),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: fraction,
                  widthFactor: 1,
                  child: ColoredBox(color: color.withValues(alpha: 0.75)),
                ),
              ),
              Center(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fraction > 0.5 ? Colors.white : color,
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

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.color,
    required this.strength,
    required this.onTap,
  });

  final int chapter;
  final Color color;

  /// 0–1: jak silně zbarvit.
  final double strength;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final s = strength.clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: s == 0 ? null : color.withValues(alpha: 0.2 + 0.65 * s),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: s == 0 ? palette.cardBorder : color.withValues(alpha: 0.8),
          ),
        ),
        child: Text(
          '$chapter',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: s > 0.5 ? Colors.white : (s == 0 ? palette.muted : color),
          ),
        ),
      ),
    );
  }
}
