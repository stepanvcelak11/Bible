part of 'prep_screen.dart';

// --- Náhled a zápisník přípravy (vedle editoru) ------------------------------

/// Otevře náhled přípravy na druhé polovině obrazovky.
void openPrepPreviewBeside(BuildContext context, WidgetRef ref, int prepId) =>
    _openBeside(
      context,
      ref,
      prepId,
      SidePage(
        'preview-$prepId',
        (_) => PrepPreviewScreen(prepId: prepId, beside: true),
      ),
    );

/// Otevře zápisník přípravy na druhé polovině obrazovky.
void openPrepScratchBeside(BuildContext context, WidgetRef ref, int prepId) =>
    _openBeside(
      context,
      ref,
      prepId,
      SidePage(
        'scratch-$prepId',
        (_) => PrepScratchScreen(prepId: prepId, beside: true),
      ),
    );

void _openBeside(
  BuildContext context,
  WidgetRef ref,
  int prepId,
  SidePage page,
) {
  // Editor se může mezitím zavřít a znovu otevřít v panelu – pracovat
  // s kontejnerem, ne s jeho ref.
  final container = ProviderScope.containerOf(context);
  if (!container.read(splitViewProvider)) {
    // Bez rozdělení je editor přes celou obrazovku: otevřít ho v levém
    // panelu a vedle stránku.
    final prefs = container.read(appPreferencesProvider);
    final tab = container.read(shellTabProvider);
    container
        .read(workspaceRequestProvider.notifier)
        .open(
          Workspace(
            name: '',
            split: true,
            tab: tab == AppTab.bible ? AppTab.study : tab,
            companion: container.read(companionTabProvider),
            swapped: prefs.splitSwapped,
            ratio: prefs.splitRatio,
            prepId: prepId,
          ),
        );
  }
  container.read(splitViewProvider.notifier).set(true);
  container.read(sidePageProvider.notifier).open(page);
}

/// Tlačítko zavření panelu vedle (vrátí tam sekci).
class _CloseBeside extends ConsumerWidget {
  const _CloseBeside();

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: S.close,
    icon: const Icon(Icons.close),
    onPressed: () => ref.read(sidePageProvider.notifier).close(),
  );
}

/// Náhled přípravy: celý text přehledně a jen ke čtení – listuje se jím
/// na jedné polovině obrazovky, zatímco na druhé se upravuje. Mění se
/// živě s editorem.
class PrepPreviewScreen extends ConsumerWidget {
  const PrepPreviewScreen({
    super.key,
    required this.prepId,
    this.beside = false,
    this.snapshot,
  });

  final int prepId;

  /// Otevřené vedle editoru (místo zpět je zavření panelu).
  final bool beside;

  /// Starší uložená verze (místo současného stavu); dole tlačítko obnovit.
  final PrepVersion? snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(
      prepProvider.select((l) => l.where((p) => p.id == prepId).firstOrNull),
    );
    final prep = snapshot?.prep ?? live;
    if (prep == null) return Scaffold(appBar: AppBar());
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final starts = ref.watch(paragraphStartsProvider).value;
    final tid = ref.watch(primaryTranslationProvider).id;
    final body = theme.textTheme.bodyLarge?.copyWith(height: 1.5);
    final children = <Widget>[
      Text(
        prep.title.isEmpty ? S.prepUntitled : prep.title,
        style: theme.textTheme.headlineSmall,
      ),
      if (prep.passages.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            prep.passages.map((p) => passageLabel(ref, p)).join(' · '),
            style: theme.textTheme.titleSmall?.copyWith(color: palette.gold),
          ),
        ),
      for (final (label, text) in [
        (S.prepIdeaMain, prep.idea),
        (S.prepIdeaAim, prep.aim),
      ])
        if (text.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      color: palette.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(text: text.trim()),
                ],
              ),
              style: body,
            ),
          ),
      const SizedBox(height: 12),
    ];
    var point = 0;
    for (final b in prep.blocks) {
      switch (b.kind) {
        case PrepBlockKind.heading:
          point++;
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 4),
              child: Text(
                '$point. ${b.text.isEmpty ? S.prepBoardNewHeading : b.text}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
          if (b.body.trim().isNotEmpty) {
            children.add(Text(b.body.trim(), style: body));
          }
        case PrepBlockKind.verse:
          final verses = b.passage == null
              ? null
              : ref.watch(passageTextProvider((tid, b.passage!))).value;
          children.add(
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: palette.gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border(left: BorderSide(color: palette.gold, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    passageLabel(ref, b.passage!),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: palette.gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    verses == null ? '…' : paragraphText(verses, starts),
                    style: const TextStyle(
                      fontFamily: appFontFamily,
                      fontSize: 17,
                      height: 1.5,
                    ),
                  ),
                  if (b.text.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        b.text.trim(),
                        style: body?.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                ],
              ),
            ),
          );
        default:
          if (b.text.trim().isEmpty) continue;
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3, right: 10),
                    child: Icon(
                      _blockIcon(b.kind),
                      size: 18,
                      color: _blockColor(b.kind),
                    ),
                  ),
                  Expanded(child: Text(b.text.trim(), style: body)),
                ],
              ),
            ),
          );
      }
    }
    if (prep.map.any((b) => b.items.isNotEmpty)) {
      children.addAll([
        const Divider(height: 36),
        Text(S.prepMap, style: theme.textTheme.titleMedium),
        for (final b in prep.map)
          if (b.items.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Text(
                b.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: _mapColor(b.color),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final i in b.items) Text('• $i', style: body),
          ],
      ]);
    }
    if (prep.scratch.trim().isNotEmpty) {
      children.addAll([
        const Divider(height: 36),
        Text(S.prepScratch, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(prep.scratch.trim(), style: body?.copyWith(color: palette.muted)),
      ]);
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !beside,
        title: Text(
          snapshot == null ? S.prepPreview : _dateTime(snapshot!.time),
        ),
        actions: [if (beside) const _CloseBeside()],
      ),
      floatingActionButton: snapshot == null
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              icon: const Icon(Icons.restore),
              label: const Text(S.prepVersionRestore),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    content: const Text(S.prepVersionRestoreAsk),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(c).pop(false),
                        child: const Text(S.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(c).pop(true),
                        child: const Text(S.prepVersionRestore),
                      ),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  Navigator.of(context).pop(true);
                }
              },
            ),
      body: ReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.paddingOf(context).bottom + (snapshot == null ? 32 : 96),
          ),
          children: children,
        ),
      ),
    );
  }
}

/// Zápisník přípravy: volné místo na myšlenky, které se píšou
/// a přepisují; hotový odstavec se jedním klepnutím přenese do přípravy.
class PrepScratchScreen extends ConsumerStatefulWidget {
  const PrepScratchScreen({
    super.key,
    required this.prepId,
    this.beside = false,
  });

  final int prepId;
  final bool beside;

  @override
  ConsumerState<PrepScratchScreen> createState() => _PrepScratchScreenState();
}

class _PrepScratchScreenState extends ConsumerState<PrepScratchScreen> {
  late final _text = TextEditingController(
    text: ref.read(prepProvider.notifier).byId(widget.prepId)?.scratch ?? '',
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Odstavec (oddělený prázdným řádkem), ve kterém je kurzor.
  (int, int) _paragraphAtCursor() {
    final t = _text.text;
    final at = _text.selection.isValid
        ? _text.selection.baseOffset.clamp(0, t.length)
        : t.length;
    var start = t.lastIndexOf('\n\n', at == 0 ? 0 : at - 1);
    start = start < 0 ? 0 : start + 2;
    var end = t.indexOf('\n\n', at);
    if (end < 0) end = t.length;
    return (start, end);
  }

  void _save() =>
      ref.read(prepProvider.notifier).setScratch(widget.prepId, _text.text);

  /// Přenese odstavec u kurzoru do přípravy jako blok [kind].
  void _moveParagraph(PrepBlockKind kind) {
    final (start, end) = _paragraphAtCursor();
    final part = _text.text.substring(start, end).trim();
    if (part.isEmpty) return;
    ref.read(prepProvider.notifier).addBlock(widget.prepId, kind, text: part);
    final rest = (_text.text.substring(0, start) + _text.text.substring(end))
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trimLeft();
    _text.text = rest;
    _save();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${S.prepAdded}: ${kind.label}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Změněno jinde (druhý zápisník) – tady se zrovna nepíše.
    ref.listen(
      prepProvider.select(
        (l) => l.where((p) => p.id == widget.prepId).firstOrNull?.scratch,
      ),
      (_, scratch) {
        if (scratch != null && !_focus.hasFocus && scratch != _text.text) {
          _text.text = scratch;
        }
      },
    );
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.beside,
        title: const Text(S.prepScratch),
        actions: [
          PopupMenuButton<PrepBlockKind>(
            tooltip: S.prepScratchMove,
            icon: const Icon(Icons.move_down),
            onSelected: _moveParagraph,
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(S.prepScratchMove)),
              for (final k in const [
                PrepBlockKind.note,
                PrepBlockKind.heading,
                PrepBlockKind.question,
                PrepBlockKind.idea,
                PrepBlockKind.illustration,
              ])
                PopupMenuItem(
                  value: k,
                  child: Row(
                    children: [
                      Icon(_blockIcon(k), size: 20, color: _blockColor(k)),
                      const SizedBox(width: 12),
                      Text(k.label),
                    ],
                  ),
                ),
            ],
          ),
          if (widget.beside) const _CloseBeside(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(
              S.prepScratchIntro,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.muted),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: TextField(
                controller: _text,
                focusNode: _focus,
                expands: true,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                textCapitalization: TextCapitalization.sentences,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(height: 1.5),
                decoration: InputDecoration(
                  hintText: S.prepScratchHint,
                  filled: true,
                  fillColor: palette.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: palette.cardBorder),
                  ),
                ),
                onChanged: (_) => _save(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
