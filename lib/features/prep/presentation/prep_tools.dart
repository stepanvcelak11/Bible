part of 'prep_screen.dart';

// --- Přehled v editoru: osnova, sbalené body, hlavní myšlenka, Zpět ----------

/// Sbalené body osnovy (id přípravy → id bodů). Pamatuje se.
class PrepFolds extends Notifier<Map<int, Set<int>>> {
  @override
  Map<int, Set<int>> build() {
    final raw = ref.read(appPreferencesProvider).prepFolded;
    if (raw == null) return const {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const {};
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (int.tryParse('$key') case final id? when value is List)
            id: {
              for (final v in value)
                if (v is int) v,
            },
      };
    } on FormatException {
      return const {};
    }
  }

  void _set(int prepId, Set<int> folded) {
    state = {...state, prepId: folded};
    ref
        .read(appPreferencesProvider)
        .setPrepFolded(
          jsonEncode({
            for (final MapEntry(:key, :value) in state.entries)
              if (value.isNotEmpty) '$key': value.toList(),
          }),
        );
  }

  void toggle(int prepId, int headingId) {
    final now = state[prepId] ?? const <int>{};
    _set(
      prepId,
      now.contains(headingId)
          ? ({...now}..remove(headingId))
          : {...now, headingId},
    );
  }

  void unfold(int prepId, int headingId) {
    if (state[prepId]?.contains(headingId) ?? false) toggle(prepId, headingId);
  }

  void setAll(int prepId, Set<int> folded) => _set(prepId, folded);
}

final prepFoldsProvider = NotifierProvider<PrepFolds, Map<int, Set<int>>>(
  PrepFolds.new,
);

/// Zapnutelné části editoru (hlavní myšlenka, osnova po straně).
class _PrepToggle extends Notifier<bool> {
  _PrepToggle(this.read, this.write);

  final bool Function(AppPreferences) read;
  final void Function(AppPreferences, bool) write;

  @override
  bool build() => read(ref.read(appPreferencesProvider));

  void set(bool value) {
    state = value;
    write(ref.read(appPreferencesProvider), value);
  }
}

final prepShowIdeaProvider = NotifierProvider<_PrepToggle, bool>(
  () => _PrepToggle((p) => p.prepShowIdea, (p, v) => p.setPrepShowIdea(v)),
);

final prepSideOutlineProvider = NotifierProvider<_PrepToggle, bool>(
  () =>
      _PrepToggle((p) => p.prepSideOutline, (p, v) => p.setPrepSideOutline(v)),
);

/// Bloky, které jsou vidět (bez obsahu sbalených bodů).
List<PrepBlock> _visibleBlocks(List<PrepBlock> blocks, Set<int> folded) {
  final out = <PrepBlock>[];
  var hidden = false;
  for (final b in blocks) {
    if (b.kind == PrepBlockKind.heading) {
      hidden = folded.contains(b.id);
      out.add(b);
    } else if (!hidden) {
      out.add(b);
    }
  }
  return out;
}

/// Bod osnovy (nebo samotný blok před prvním bodem) i s tím, co pod ním je.
List<PrepBlock> _sectionBlocks(List<PrepBlock> blocks, int id) {
  final start = blocks.indexWhere((b) => b.id == id);
  if (start < 0) return const [];
  if (blocks[start].kind != PrepBlockKind.heading) return [blocks[start]];
  var end = start + 1;
  while (end < blocks.length && blocks[end].kind != PrepBlockKind.heading) {
    end++;
  }
  return blocks.sublist(start, end);
}

/// Id bodu, pod který blok [id] patří (null = úvod před prvním bodem).
int? _headingOf(List<PrepBlock> blocks, int? id) {
  int? heading;
  for (final b in blocks) {
    if (b.kind == PrepBlockKind.heading) heading = b.id;
    if (b.id == id) return heading;
  }
  return null;
}

/// Tlačítka Zpět / Znovu v liště editoru.
class _UndoRedo extends ConsumerWidget {
  const _UndoRedo({required this.prepId});

  final int prepId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(prepProvider.notifier);
    return ListenableBuilder(
      listenable: c.historyChanges,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: '${S.prepUndo} (Ctrl+Z)',
            icon: const Icon(Icons.undo),
            onPressed: c.canUndo(prepId) ? () => prepUndo(prepId, c) : null,
          ),
          IconButton(
            tooltip: '${S.prepRedo} (Ctrl+Y)',
            icon: const Icon(Icons.redo),
            onPressed: c.canRedo(prepId)
                ? () => prepUndo(prepId, c, redo: true)
                : null,
          ),
        ],
      ),
    );
  }
}

/// Zpět / Znovu: pole, ve kterém se píše, nejdřív pustí text, aby se
/// do něj vrácený stav propsal.
void prepUndo(int prepId, PrepController c, {bool redo = false}) {
  FocusManager.instance.primaryFocus?.unfocus();
  redo ? c.redo(prepId) : c.undo(prepId);
}

/// Karta „Hlavní myšlenka“ nahoře v přípravě (jde vypnout).
class _IdeaCard extends ConsumerStatefulWidget {
  const _IdeaCard({required this.prep});

  final Prep prep;

  @override
  ConsumerState<_IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends ConsumerState<_IdeaCard> {
  late final _idea = TextEditingController(text: widget.prep.idea);
  late final _aim = TextEditingController(text: widget.prep.aim);
  final _ideaFocus = FocusNode();
  final _aimFocus = FocusNode();

  @override
  void didUpdateWidget(_IdeaCard old) {
    super.didUpdateWidget(old);
    _sync(_idea, _ideaFocus, widget.prep.idea);
    _sync(_aim, _aimFocus, widget.prep.aim);
  }

  @override
  void dispose() {
    _idea.dispose();
    _aim.dispose();
    _ideaFocus.dispose();
    _aimFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final c = ref.read(prepProvider.notifier);
    Widget field(
      String label,
      String hint,
      TextEditingController text,
      FocusNode focus,
      void Function(String) onChanged, {
      bool strong = false,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.gold,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        TextField(
          controller: text,
          focusNode: focus,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          style: strong
              ? theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                )
              : theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
          ),
          onChanged: onChanged,
        ),
      ],
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 6),
      decoration: BoxDecoration(
        color: palette.gold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                field(
                  S.prepIdeaMain,
                  S.prepIdeaMainHint,
                  _idea,
                  _ideaFocus,
                  (v) => c.setIdea(widget.prep.id, idea: v),
                  strong: true,
                ),
                const SizedBox(height: 4),
                field(
                  S.prepIdeaAim,
                  S.prepIdeaAimHint,
                  _aim,
                  _aimFocus,
                  (v) => c.setIdea(widget.prep.id, aim: v),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: S.close,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close, size: 18, color: palette.muted),
            onPressed: () {
              ref.read(prepShowIdeaProvider.notifier).set(false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(S.prepIdeaHidden),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Osnova přípravy: body s délkou; klepnutím se na bod skočí. Bod, ve
/// kterém se právě píše, je zvýrazněný.
class _OutlineList extends ConsumerWidget {
  const _OutlineList({
    required this.prepId,
    required this.active,
    required this.onJump,
    this.onClose,
  });

  final int prepId;
  final ValueNotifier<int?> active;
  final void Function(int blockId) onJump;

  /// Zavřít postranní osnovu.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final blocks = ref.watch(
      prepProvider.select(
        (l) =>
            l.where((p) => p.id == prepId).firstOrNull?.blocks ??
            const <PrepBlock>[],
      ),
    );
    final folded = ref.watch(prepFoldsProvider)[prepId] ?? const <int>{};
    final headings = [
      for (final b in blocks)
        if (b.kind == PrepBlockKind.heading) b,
    ];
    final intro =
        blocks.isNotEmpty && blocks.first.kind != PrepBlockKind.heading
        ? blocks.first
        : null;
    final wpm = ref.watch(prepPaceProvider);
    Widget tile(PrepBlock b, String label, int? number, bool isActive) {
      final (own, bible) = _wordsOf(ref, _sectionBlocksWithIntro(blocks, b));
      final minutes = own + bible == 0
          ? null
          : _estimateMinutes(own, bible, wpm);
      return Material(
        color: isActive
            ? palette.gold.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onJump(b.id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    number == null ? '•' : '$number.',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: palette.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: isActive
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      if (minutes != null)
                        Text(
                          '${_formatNumber(own)} sl. · ≈ $minutes min',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (folded.contains(b.id))
                  Icon(Icons.unfold_more, size: 16, color: palette.muted),
              ],
            ),
          ),
        ),
      );
    }

    return ValueListenableBuilder<int?>(
      valueListenable: active,
      builder: (context, activeId, _) {
        final current = _headingOf(blocks, activeId);
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      S.prepOutlineTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (headings.isNotEmpty)
                    IconButton(
                      tooltip: folded.length >= headings.length
                          ? S.prepUnfoldAll
                          : S.prepFoldAll,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        folded.length >= headings.length
                            ? Icons.unfold_more
                            : Icons.unfold_less,
                        size: 20,
                      ),
                      onPressed: () => ref
                          .read(prepFoldsProvider.notifier)
                          .setAll(
                            prepId,
                            folded.length >= headings.length
                                ? {}
                                : {for (final h in headings) h.id},
                          ),
                    ),
                  if (onClose != null)
                    IconButton(
                      tooltip: S.close,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onClose,
                    ),
                ],
              ),
            ),
            if (intro != null)
              tile(
                intro,
                intro.passage != null
                    ? passageLabel(ref, intro.passage!)
                    : (intro.text.trim().isEmpty
                          ? S.prepOutlineIntroLabel
                          : intro.text.trim().split('\n').first),
                null,
                current == null && activeId != null,
              ),
            for (final (i, h) in headings.indexed)
              tile(
                h,
                h.text.isEmpty ? S.prepBoardNewHeading : h.text,
                i + 1,
                current == h.id,
              ),
            if (headings.isEmpty)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  S.prepOutlineEmpty,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Bod i s bloky pod ním; u úvodu (blok před prvním bodem) vše do
/// prvního bodu.
List<PrepBlock> _sectionBlocksWithIntro(List<PrepBlock> blocks, PrepBlock b) {
  if (b.kind == PrepBlockKind.heading) return _sectionBlocks(blocks, b.id);
  final first = blocks.indexWhere((x) => x.kind == PrepBlockKind.heading);
  return blocks.sublist(0, first < 0 ? blocks.length : first);
}

/// Osnova jako list (na úzké obrazovce).
Future<void> _showOutlineSheet(
  BuildContext context,
  int prepId,
  ValueNotifier<int?> active,
  void Function(int) onJump,
) => showAppSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheet) => SizedBox(
    height: MediaQuery.sizeOf(sheet).height * 0.6,
    child: _OutlineList(
      prepId: prepId,
      active: active,
      onJump: (id) {
        Navigator.of(sheet).pop();
        onJump(id);
      },
    ),
  ),
);

// --- Tlačítko „+“ -------------------------------------------------------------

const _addKinds = [
  PrepBlockKind.verse,
  PrepBlockKind.note,
  PrepBlockKind.heading,
  PrepBlockKind.question,
  PrepBlockKind.illustration,
  PrepBlockKind.idea,
];

/// Položky nabídky „Přidat“ (druhy bloků).
List<Widget> _addMenuItems(
  void Function(PrepBlockKind) onAdd, {
  List<PrepBlockKind> kinds = _addKinds,
}) => [
  for (final k in kinds)
    MenuItemButton(
      leadingIcon: Icon(_blockIcon(k), color: _blockColor(k)),
      onPressed: () => onAdd(k),
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Text(k.label),
      ),
    ),
];

/// Jedno tlačítko „+ Přidat“ – nabídne druhy bloků; nový blok se vloží
/// za místo, kde se právě píše.
class _AddFab extends StatelessWidget {
  const _AddFab({required this.onAdd});

  final void Function(PrepBlockKind) onAdd;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    alignmentOffset: const Offset(0, 8),
    menuChildren: _addMenuItems(onAdd),
    builder: (context, menu, _) => FloatingActionButton.extended(
      heroTag: null,
      tooltip: S.prepAdd,
      icon: const Icon(Icons.add),
      label: const Text(S.prepAdd),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

/// Malé „+ Přidat do bodu“ pod bodem osnovy.
class _AddToPoint extends StatelessWidget {
  const _AddToPoint({required this.onAdd});

  final void Function(PrepBlockKind) onAdd;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return MenuAnchor(
      menuChildren: _addMenuItems(
        onAdd,
        kinds: [
          for (final k in _addKinds)
            if (k != PrepBlockKind.heading) k,
        ],
      ),
      builder: (context, menu, _) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 16, color: palette.gold),
              const SizedBox(width: 4),
              Text(
                S.prepAddToPoint,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Rychlé vkládání lomítkem ---------------------------------------------

/// Příkaz napsaný na řádek: „/J 3,16“, „/otázka Proč?“, „/bod Úvod“.
typedef _Slash = ({PrepBlockKind kind, String text, Passage? passage});

const _slashWords = {
  'bod': PrepBlockKind.heading,
  'nadpis': PrepBlockKind.heading,
  'poznamka': PrepBlockKind.note,
  'pozn': PrepBlockKind.note,
  'otazka': PrepBlockKind.question,
  'ilustrace': PrepBlockKind.illustration,
  'pribeh': PrepBlockKind.illustration,
  'napad': PrepBlockKind.idea,
  'vers': PrepBlockKind.verse,
  'text': PrepBlockKind.verse,
};

/// Rozpozná příkaz s lomítkem (bez lomítka na začátku = null).
_Slash? _parseSlash(String line, List<Book> books) {
  final t = line.trim();
  if (!t.startsWith('/') || t.length < 2) return null;
  final body = t.substring(1).trim();
  final word = body.split(RegExp(r'\s+')).first;
  final rest = body.substring(word.length).trim();
  if (_slashWords[foldCzech(word)] case final k?) {
    final passage = k == PrepBlockKind.verse && rest.isNotEmpty
        ? parsePassageInput(rest, books)
        : null;
    return (
      kind: k,
      text: k == PrepBlockKind.verse ? '' : rest,
      passage: passage,
    );
  }
  final p = parsePassageInput(body, books);
  if (p == null) return null;
  return (kind: PrepBlockKind.verse, text: '', passage: p);
}

/// Řádek s kurzorem (začátek, konec), pokud začíná lomítkem.
(int, int)? _slashLine(TextEditingValue v) {
  final at = v.selection.isValid ? v.selection.baseOffset : -1;
  if (at < 0 || at > v.text.length) return null;
  final start = at == 0 ? 0 : v.text.lastIndexOf('\n', at - 1) + 1;
  var end = v.text.indexOf('\n', at);
  if (end < 0) end = v.text.length;
  if (start >= v.text.length || v.text[start] != '/') return null;
  return (start, end);
}

/// Návrhy pod polem, ve kterém se píše příkaz s lomítkem.
class _SlashHints extends ConsumerWidget {
  const _SlashHints({
    required this.controller,
    required this.focus,
    required this.onRun,
  });

  final TextEditingController controller;
  final FocusNode focus;

  /// Provede příkaz na řádku [start]–[end].
  final void Function(_Slash slash, int start, int end) onRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListenableBuilder(
    listenable: Listenable.merge([controller, focus]),
    builder: (context, _) {
      if (!focus.hasFocus) return const SizedBox.shrink();
      final line = _slashLine(controller.value);
      if (line == null) return const SizedBox.shrink();
      final (start, end) = line;
      final text = controller.text.substring(start, end);
      final books = ref.read(booksProvider);
      final parsed = _parseSlash(text, books);
      final typed = foldCzech(text.substring(1).split(' ').first);
      final palette = AppPalette.of(context);
      final chips = <Widget>[
        if (parsed case final s? when s.passage != null)
          ActionChip(
            avatar: Icon(
              _blockIcon(PrepBlockKind.verse),
              size: 18,
              color: _blockColor(PrepBlockKind.verse),
            ),
            label: Text(S.prepSlashVerse(passageLabel(ref, s.passage!))),
            onPressed: () => onRun(s, start, end),
          )
        else ...[
          for (final k in _addKinds)
            if (foldCzech(k.label).startsWith(typed) || typed.isEmpty)
              ActionChip(
                avatar: Icon(_blockIcon(k), size: 18, color: _blockColor(k)),
                label: Text('/${k.label.toLowerCase()}'),
                onPressed: () {
                  final rest = text
                      .substring(1)
                      .trim()
                      .split(RegExp(r'\s+'))
                      .skip(1)
                      .join(' ');
                  onRun(
                    (
                      kind: k,
                      text: k == PrepBlockKind.verse ? '' : rest,
                      passage: null,
                    ),
                    start,
                    end,
                  );
                },
              ),
        ],
      ];
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2, right: 8),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...chips,
            Text(
              parsed == null ? S.prepSlashHelp : S.prepSlashHint,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: palette.muted),
            ),
          ],
        ),
      );
    },
  );
}

// --- Režim psaní ---------------------------------------------------------------

/// Jen jeden bod (nebo blok) přes celou plochu, větším písmem. Ostatní
/// části aplikace (druhá polovina obrazovky) zůstávají, jak byly.
class PrepFocusScreen extends ConsumerStatefulWidget {
  const PrepFocusScreen({
    super.key,
    required this.prepId,
    required this.blockId,
  });

  final int prepId;
  final int blockId;

  @override
  ConsumerState<PrepFocusScreen> createState() => _PrepFocusScreenState();
}

class _PrepFocusScreenState extends ConsumerState<PrepFocusScreen> {
  late int _blockId = widget.blockId;
  final _active = ValueNotifier<int?>(null);
  int? _focusNew;

  @override
  void dispose() {
    _active.dispose();
    super.dispose();
  }

  void _add(PrepBlockKind k) {
    final c = ref.read(prepProvider.notifier);
    final prep = c.byId(widget.prepId);
    if (prep == null) return;
    final section = _sectionBlocks(prep.blocks, _blockId);
    final heading = section.firstOrNull?.kind == PrepBlockKind.heading;
    if (k == PrepBlockKind.verse) {
      _addVerse(
        context,
        ref,
        widget.prepId,
        after: heading ? null : _blockId,
        section: heading ? _blockId : null,
      );
      return;
    }
    final b = c.addBlock(
      widget.prepId,
      k,
      after: heading ? null : _blockId,
      section: heading ? _blockId : null,
    );
    setState(() => _focusNew = b.id);
  }

  @override
  Widget build(BuildContext context) {
    final prep = ref.watch(
      prepProvider.select(
        (l) => l.where((p) => p.id == widget.prepId).firstOrNull,
      ),
    );
    if (prep == null) return Scaffold(appBar: AppBar());
    final section = _sectionBlocks(prep.blocks, _blockId);
    final headings = [
      for (final b in prep.blocks)
        if (b.kind == PrepBlockKind.heading) b.id,
    ];
    final at = headings.indexOf(_blockId);
    final focusNew = _focusNew;
    _focusNew = null;
    final media = MediaQuery.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          section.firstOrNull?.kind == PrepBlockKind.heading
              ? '${at + 1}. ${section.first.text.isEmpty ? S.prepBoardNewHeading : section.first.text}'
              : S.prepFocusMode,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          _UndoRedo(prepId: widget.prepId),
          IconButton(
            tooltip: S.prepFocusPrev,
            icon: const Icon(Icons.keyboard_arrow_up),
            onPressed: at > 0
                ? () => setState(() => _blockId = headings[at - 1])
                : null,
          ),
          IconButton(
            tooltip: S.prepFocusNext,
            icon: const Icon(Icons.keyboard_arrow_down),
            onPressed: at >= 0 && at < headings.length - 1
                ? () => setState(() => _blockId = headings[at + 1])
                : null,
          ),
        ],
      ),
      floatingActionButton: _AddFab(onAdd: _add),
      body: MediaQuery(
        data: media.copyWith(
          textScaler: TextScaler.linear(media.textScaler.scale(1) * 1.18),
        ),
        child: ReadableWidth(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              for (final (i, b) in section.indexed)
                _BlockCard(
                  key: ValueKey(b.id),
                  prepId: widget.prepId,
                  block: b,
                  index: i,
                  inSection: i > 0,
                  autofocus: b.id == focusNew,
                  active: _active,
                  onAdd: (k) => _add(k),
                  reorderable: false,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openFocus(BuildContext context, int prepId, int blockId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrepFocusScreen(prepId: prepId, blockId: blockId),
      ),
    );

// --- Historie verzí ------------------------------------------------------------

class PrepVersionsScreen extends ConsumerStatefulWidget {
  const PrepVersionsScreen({super.key, required this.prepId});

  final int prepId;

  @override
  ConsumerState<PrepVersionsScreen> createState() => _PrepVersionsScreenState();
}

class _PrepVersionsScreenState extends ConsumerState<PrepVersionsScreen> {
  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final c = ref.read(prepProvider.notifier);
    ref.watch(prepProvider);
    final versions = c.versions(widget.prepId);
    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(title: const Text(S.prepVersions)),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          icon: const Icon(Icons.save_outlined),
          label: const Text(S.prepVersionSave),
          onPressed: () {
            c.saveVersion(widget.prepId, PrepVersionKind.manual);
            setState(() {});
            _snack(S.prepVersionSaved);
          },
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          children: [
            Text(
              S.prepVersionsIntro,
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 10),
            if (versions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(S.prepVersionsEmpty, textAlign: TextAlign.center),
              ),
            for (final v in versions)
              Card(
                child: ListTile(
                  leading: Icon(switch (v.kind) {
                    PrepVersionKind.auto => Icons.history,
                    PrepVersionKind.manual => Icons.save_outlined,
                    PrepVersionKind.beforePreaching => Icons.slideshow_outlined,
                    PrepVersionKind.beforeRestore => Icons.restore,
                  }, color: palette.gold),
                  title: Text(_dateTime(v.time)),
                  subtitle: Text(
                    '${v.kind.label} · ${S.prepVersionWords(v.prep.words, v.prep.blocks.where((b) => b.kind == PrepBlockKind.heading).length)}'
                    '\n${v.prep.title.isEmpty ? S.prepUntitled : v.prep.title}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: S.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      c.deleteVersion(v);
                      setState(() {});
                    },
                  ),
                  onTap: () async {
                    final restore = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => PrepPreviewScreen(
                          prepId: widget.prepId,
                          snapshot: v,
                        ),
                      ),
                    );
                    if (restore == true && mounted) {
                      c.restoreVersion(v);
                      setState(() {});
                      _snack(S.prepVersionRestored);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
