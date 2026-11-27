part of 'prep_screen.dart';

// --- Mapa osnovy ---------------------------------------------------------------

/// Co se na mapě osnovy táhne: blok (kartička), nebo celý bod (sloupec).
@immutable
class _BoardDrag {
  const _BoardDrag(this.block, {this.section = false});

  final PrepBlock block;

  /// Táhne se celý bod i s obsahem.
  final bool section;
}

/// Bod osnovy a bloky pod ním (u úvodu bez bodu [heading] = null).
typedef _Section = ({PrepBlock? heading, List<PrepBlock> blocks});

List<_Section> _sections(List<PrepBlock> blocks) {
  final out = <_Section>[(heading: null, blocks: <PrepBlock>[])];
  for (final b in blocks) {
    if (b.kind == PrepBlockKind.heading) {
      out.add((heading: b, blocks: <PrepBlock>[]));
    } else {
      out.last.blocks.add(b);
    }
  }
  // Prázdný úvod není potřeba ukazovat, když jsou body.
  if (out.first.blocks.isEmpty && out.length > 1) out.removeAt(0);
  return out;
}

void openPrepBoard(BuildContext context, int prepId) => Navigator.of(context)
    .push(
      MaterialPageRoute<void>(builder: (_) => PrepBoardScreen(prepId: prepId)),
    );

/// Mapa osnovy: body jako sloupce, bloky jako kartičky. Tažením se
/// kartičky přesouvají mezi body a body (i s obsahem) mezi sebou.
class PrepBoardScreen extends ConsumerStatefulWidget {
  const PrepBoardScreen({super.key, required this.prepId});

  final int prepId;

  @override
  ConsumerState<PrepBoardScreen> createState() => _PrepBoardScreenState();
}

class _PrepBoardScreenState extends ConsumerState<PrepBoardScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Při tažení k okraji plochy posunout sloupce do strany.
  void _edge(Offset global) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !_scroll.hasClients) return;
    final x = box.globalToLocal(global).dx;
    const edge = 56.0;
    final w = box.size.width;
    final d = x < edge
        ? -(edge - x) / 2
        : x > w - edge
        ? (x - (w - edge)) / 2
        : 0.0;
    if (d == 0) return;
    final p = _scroll.position;
    _scroll.jumpTo((p.pixels + d).clamp(p.minScrollExtent, p.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final prep = ref.watch(
      prepProvider.select(
        (l) => l.where((p) => p.id == widget.prepId).firstOrNull,
      ),
    );
    if (prep == null) return Scaffold(appBar: AppBar());
    final controller = ref.read(prepProvider.notifier);
    final sections = _sections(prep.blocks);
    final palette = AppPalette.of(context);
    final width = MediaQuery.sizeOf(context).width;
    // Na telefonu skoro celá šířka (vedlejší sloupec vykukuje).
    final column = math.min(300.0, width * 0.8);
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.prepBoard),
        actions: [
          IconButton(
            tooltip: S.prepBoardAddHeading,
            icon: const Icon(Icons.playlist_add),
            onPressed: () => controller.addBlock(
              prep.id,
              PrepBlockKind.heading,
              text: S.prepBoardNewHeading,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              S.prepBoardIntro,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.muted),
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              children: [
                for (final s in sections)
                  SizedBox(
                    width: column,
                    child: _BoardColumn(prep: prep, section: s, onEdge: _edge),
                  ),
                // Pustit bod sem = přesunout ho na konec.
                _BoardEnd(prepId: prep.id, onEdge: _edge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardColumn extends ConsumerWidget {
  const _BoardColumn({
    required this.prep,
    required this.section,
    required this.onEdge,
  });

  final Prep prep;
  final _Section section;
  final ValueChanged<Offset> onEdge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final controller = ref.read(prepProvider.notifier);
    final heading = section.heading;
    final color = _blockColor(PrepBlockKind.heading);

    final header = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              heading == null
                  ? S.prepBoardIntroColumn
                  : (heading.text.isEmpty
                        ? S.prepBoardNewHeading
                        : heading.text),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${section.blocks.length}',
            style: theme.textTheme.labelMedium?.copyWith(color: palette.muted),
          ),
          if (heading != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.drag_indicator, size: 18, color: palette.muted),
          ],
        ],
      ),
    );

    // Záhlaví bodu: táhnout celý bod; pustit jiný bod sem = před tento.
    final top = heading == null
        ? header
        : DragTarget<_BoardDrag>(
            onWillAcceptWithDetails: (d) =>
                d.data.section && d.data.block.id != heading.id,
            onMove: (d) => onEdge(d.offset),
            onAcceptWithDetails: (d) => controller.moveSection(
              prep.id,
              d.data.block.id,
              before: heading.id,
            ),
            builder: (context, candidates, _) => _Highlight(
              on: candidates.isNotEmpty,
              child: DualDraggable<_BoardDrag>(
                data: _BoardDrag(heading, section: true),
                feedback: SizedBox(
                  width: 240,
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(14),
                    child: header,
                  ),
                ),
                child: GestureDetector(
                  onTap: () => _editBlockText(context, ref, prep.id, heading),
                  child: header,
                ),
              ),
            ),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: palette.card.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              top,
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    for (final b in section.blocks)
                      _BoardCard(prep: prep, block: b, onEdge: onEdge),
                    // Konec bodu: sem se pustí kartička na konec.
                    DragTarget<_BoardDrag>(
                      onWillAcceptWithDetails: (d) => !d.data.section,
                      onMove: (d) => onEdge(d.offset),
                      onAcceptWithDetails: (d) => controller.moveBlockTo(
                        prep.id,
                        d.data.block.id,
                        section: heading?.id,
                      ),
                      builder: (context, candidates, _) => _Highlight(
                        on: candidates.isNotEmpty,
                        child: Container(
                          height: 72,
                          alignment: Alignment.center,
                          child: Text(
                            section.blocks.isEmpty
                                ? S.prepBoardEmpty
                                : S.prepBoardDropHere,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartička bloku; pustit jinou kartičku na ni = před ni.
class _BoardCard extends ConsumerWidget {
  const _BoardCard({
    required this.prep,
    required this.block,
    required this.onEdge,
  });

  final Prep prep;
  final PrepBlock block;
  final ValueChanged<Offset> onEdge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final b = block;
    final color = _blockColor(b.kind);
    final title = b.passage == null
        ? b.kind.label
        : passageLabel(ref, b.passage!);
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_blockIcon(b.kind), size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (b.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              b.text.trim(),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
    return DragTarget<_BoardDrag>(
      onWillAcceptWithDetails: (d) =>
          !d.data.section && d.data.block.id != b.id,
      onMove: (d) => onEdge(d.offset),
      onAcceptWithDetails: (d) => ref
          .read(prepProvider.notifier)
          .moveBlockTo(prep.id, d.data.block.id, before: b.id),
      builder: (context, candidates, _) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          children: [
            // Kam se kartička vloží: čára nad touto kartičkou.
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              height: candidates.isEmpty ? 0 : 4,
              margin: EdgeInsets.only(bottom: candidates.isEmpty ? 0 : 6),
              decoration: BoxDecoration(
                color: palette.gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            DualDraggable<_BoardDrag>(
              data: _BoardDrag(b),
              feedback: SizedBox(
                width: 240,
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(12),
                  child: card,
                ),
              ),
              child: GestureDetector(
                onTap: () => _editBlockText(context, ref, prep.id, b),
                child: card,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardEnd extends ConsumerWidget {
  const _BoardEnd({required this.prepId, required this.onEdge});

  final int prepId;
  final ValueChanged<Offset> onEdge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return DragTarget<_BoardDrag>(
      onWillAcceptWithDetails: (d) => d.data.section,
      onMove: (d) => onEdge(d.offset),
      onAcceptWithDetails: (d) =>
          ref.read(prepProvider.notifier).moveSection(prepId, d.data.block.id),
      builder: (context, candidates, _) => Container(
        width: 120,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: candidates.isEmpty ? palette.cardBorder : palette.gold,
            width: candidates.isEmpty ? 1 : 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            S.prepBoardEnd,
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.muted),
          ),
        ),
      ),
    );
  }
}

/// Zvýraznění místa, kam jde pustit.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gold = AppPalette.of(context).gold;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: on ? gold : Colors.transparent, width: 2),
        color: on ? gold.withValues(alpha: 0.08) : null,
      ),
      child: child,
    );
  }
}

/// Rychlá úprava textu kartičky (u verše komentář, u bodu název).
Future<void> _editBlockText(
  BuildContext context,
  WidgetRef ref,
  int prepId,
  PrepBlock block,
) async {
  final text = TextEditingController(text: block.text);
  final v = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(
        block.passage == null
            ? block.kind.label
            : passageLabel(ref, block.passage!),
      ),
      content: TextField(
        controller: text,
        autofocus: true,
        maxLines: null,
        minLines: 2,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: _blockHint(block.kind)),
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
  if (v == null) return;
  final controller = ref.read(prepProvider.notifier);
  final now = controller
      .byId(prepId)
      ?.blocks
      .where((b) => b.id == block.id)
      .firstOrNull;
  if (now != null) controller.updateBlock(prepId, now.copyWith(text: v));
}
