part of 'prep_screen.dart';

// --- Kde jsem o tomhle už kázal ---------------------------------------------

/// U verše v přípravě: v kterých dalších přípravách už místo je a co jste
/// k němu tehdy napsali.
Future<void> _showPassageUses(
  BuildContext context,
  WidgetRef ref,
  Passage passage,
  List<(Prep, String)> uses,
) => showAppSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            '${passageLabel(ref, passage)} · ${S.prepUsesTitle}',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            S.prepUsesIntro,
            style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 10),
          for (final (p, comment) in uses)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  p.preached.isEmpty
                      ? Icons.edit_note
                      : Icons.check_circle_outline,
                  color: palette.gold,
                ),
                title: Text(p.title.isEmpty ? S.prepUntitled : p.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        p.kind.label,
                        if (p.series.isNotEmpty) p.series,
                        if (p.preached.lastOrNull case final d?)
                          '${S.prepPreachedShort} ${_date(d.date)}'
                              '${d.place.isEmpty ? '' : ' · ${d.place}'}'
                        else if (p.date case final d?)
                          _date(d),
                      ].join(' · '),
                    ),
                    if (comment.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          comment,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).pop();
                  openPrep(context, p.id);
                },
              ),
            ),
        ],
      ),
    );
  },
);

// --- Série kázání ------------------------------------------------------------

/// Výběr série pro přípravu: existující, nová, nebo žádná.
Future<void> _pickSeries(BuildContext context, WidgetRef ref, Prep prep) async {
  final names = prepSeriesNames(ref.read(prepProvider));
  final text = TextEditingController(text: prep.series);
  final result = await showAppSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.prepSeries, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(S.prepSeriesIntro, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(
            controller: text,
            autofocus: names.isEmpty,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: S.prepSeriesHint,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(context).pop(v),
          ),
          if (names.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final n in names)
                  ChoiceChip(
                    label: Text(n),
                    selected: n == prep.series,
                    onSelected: (_) => Navigator.of(context).pop(n),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              if (prep.series.isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.of(context).pop(''),
                  child: const Text(S.prepSeriesRemove),
                ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(text.text),
                child: const Text(S.save),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  text.dispose();
  if (result == null) return;
  ref.read(prepProvider.notifier).setSeries(prep.id, result);
}

void openSeries(BuildContext context, String name) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => PrepSeriesScreen(name: name)));

/// Přehled série: kázání v pořadí, které kapitoly jsou pokryté a co dál.
class PrepSeriesScreen extends ConsumerWidget {
  const PrepSeriesScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final preps = seriesPreps(ref.watch(prepProvider), name);
    final tid = ref.watch(primaryTranslationProvider).id;
    final counts = ref.watch(chapterCountsProvider(tid)).value ?? const {};
    final books = ref.watch(booksProvider);
    // Knihy série v pořadí, jak se v ní objevily.
    final bookIds = <int>{
      for (final p in preps)
        for (final x in p.passages) x.bookId,
    };
    final next = nextSeriesPassage(preps, (b) => counts[b] ?? 0);
    final done = preps.where((p) => p.preached.isNotEmpty).length;

    Future<void> addNext() async {
      final controller = ref.read(prepProvider.notifier);
      final created = controller.create(
        kind: preps.lastOrNull?.kind ?? PrepKind.sermon,
        passages: [?next],
      );
      controller.setSeries(created.id, name);
      openPrep(context, created.id);
    }

    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(
          title: Text(name),
          actions: [
            PinButton(pinKey: seriesPinKey(name)),
            IconButton(
              tooltip: S.prepSeriesRename,
              icon: const Icon(Icons.drive_file_rename_outline),
              onPressed: () async {
                final text = TextEditingController(text: name);
                final v = await showDialog<String>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text(S.prepSeriesRename),
                    content: TextField(
                      controller: text,
                      autofocus: true,
                      onSubmitted: (v) => Navigator.of(c).pop(v),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(c).pop(),
                        child: const Text(S.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(c).pop(text.text),
                        child: const Text(S.save),
                      ),
                    ],
                  ),
                );
                text.dispose();
                if (v == null || v.trim().isEmpty || !context.mounted) return;
                final controller = ref.read(prepProvider.notifier);
                for (final p in preps) {
                  controller.setSeries(p.id, v);
                }
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => PrepSeriesScreen(name: v.trim()),
                  ),
                );
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addNext,
          icon: const Icon(Icons.add),
          label: Text(
            next == null
                ? S.prepSeriesNext
                : '${S.prepSeriesNext}: ${passageLabel(ref, next)}',
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            MediaQuery.paddingOf(context).bottom + 96,
          ),
          children: [
            Text(
              S.prepSeriesStats(preps.length, done),
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 10),
            // Pokrytí knih: kapitoly kázané / připravené / zbývající.
            for (final b in bookIds)
              if ((counts[b] ?? 0) > 0)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          books[b - 1].name,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (var c = 1; c <= counts[b]!; c++)
                              _ChapterCell(
                                chapter: c,
                                state: _chapterState(preps, b, c),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          S.prepSeriesLegend,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            for (final (i, p) in preps.indexed)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: palette.gold.withValues(
                      alpha: p.preached.isEmpty ? 0.12 : 0.85,
                    ),
                    foregroundColor: p.preached.isEmpty
                        ? palette.gold
                        : Colors.white,
                    child: Text('${i + 1}'),
                  ),
                  title: Text(p.title.isEmpty ? S.prepUntitled : p.title),
                  subtitle: Text(
                    [
                      for (final x in p.passages) passageLabel(ref, x),
                      if (p.date case final d?) _date(d),
                      if (p.preached.isNotEmpty) S.prepPreachedShort,
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPrep(context, p.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 0 = nic, 1 = připravené, 2 = kázané.
int _chapterState(List<Prep> preps, int book, int chapter) {
  var state = 0;
  final whole = Passage(book, chapter, 0, 0);
  for (final p in preps) {
    if (p.passages.any((x) => passagesOverlap(x, whole))) {
      state = math.max(state, p.preached.isEmpty ? 1 : 2);
    }
  }
  return state;
}

class _ChapterCell extends StatelessWidget {
  const _ChapterCell({required this.chapter, required this.state});

  final int chapter;
  final int state;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: switch (state) {
          2 => palette.gold,
          1 => palette.gold.withValues(alpha: 0.18),
          _ => Colors.transparent,
        },
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: state == 0 ? palette.cardBorder : palette.gold,
        ),
      ),
      child: Text(
        '$chapter',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: switch (state) {
            2 => Colors.white,
            1 => palette.gold,
            _ => palette.muted,
          },
        ),
      ),
    );
  }
}
