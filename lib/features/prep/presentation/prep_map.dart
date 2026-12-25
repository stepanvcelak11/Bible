part of 'prep_screen.dart';

// --- Myšlenková mapa přípravy ------------------------------------------------

/// Barvy větví mapy.
const _mapColors = [
  Color(0xFFB07A2A),
  Color(0xFF3F7CAC),
  Color(0xFF8A6A3A),
  Color(0xFF3E8E5E),
  Color(0xFFC0603A),
  Color(0xFF7C5BA6),
  Color(0xFF2E8A8A),
  Color(0xFFA0486A),
];

Color _mapColor(int i) => _mapColors[i % _mapColors.length];

/// Mapa přípravy: uložená, nebo výchozí větve (zatím prázdné).
/// Mapa přípravy; prázdná začne výchozími větvemi a ve větvi Texty jsou
/// rovnou biblická místa přípravy (popisky přes [label]).
List<PrepMapBranch> prepMapOf(Prep prep, {String Function(Passage)? label}) =>
    prep.map.isNotEmpty
    ? prep.map
    : [
        for (final (i, (t, _)) in prepMapDefaults.indexed)
          PrepMapBranch(
            t,
            color: i,
            items: i == 1 && label != null
                ? [for (final p in prep.passages) label(p)]
                : const [],
          ),
      ];

void openPrepMap(BuildContext context, int prepId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => PrepMapScreen(prepId: prepId)));

/// Otevře mapu na druhé polovině obrazovky.
void openPrepMapBeside(BuildContext context, WidgetRef ref, int prepId) =>
    _openBeside(
      context,
      ref,
      prepId,
      SidePage(
        'map-$prepId',
        (_) => PrepMapScreen(prepId: prepId, beside: true),
      ),
    );

/// Shrnutí mapy jako text (pro kopírování, náhled a export).
String prepMapSummary(Prep prep) {
  final out = StringBuffer();
  if (prep.idea.trim().isNotEmpty) {
    out.writeln('${S.prepIdeaMain}: ${prep.idea.trim()}');
  }
  for (final b in prep.map) {
    final items = [
      for (final i in b.items)
        if (i.trim().isNotEmpty) i.trim(),
    ];
    if (items.isEmpty) continue;
    out.writeln();
    out.writeln(b.title);
    for (final i in items) {
      out.writeln('• ${i.replaceAll('\n', ' ')}');
    }
  }
  return out.toString().trim();
}

// Rozložení: hlavní myšlenka uprostřed, větve dokola, myšlenky každé větve
// ve vlastní výseči dál od středu (aby se větve nepřekrývaly).
const _centerSize = Size(220, 110);
const _branchSize = Size(160, 58);
const _itemSize = Size(176, 70);
const _addSize = Size(44, 44);

/// Obdélníky všech bublin mapy (střed, větve, myšlenky, „+“) – pro testy.
@visibleForTesting
List<Rect> prepMapBubbleRects(List<PrepMapBranch> map) {
  final l = _MapLayout(map);
  return [
    Rect.fromCenter(
      center: l.center,
      width: _centerSize.width,
      height: _centerSize.height,
    ),
    for (final b in l.branches)
      Rect.fromCenter(
        center: b,
        width: _branchSize.width,
        height: _branchSize.height,
      ),
    for (final items in l.itemsRaw)
      for (final (j, p) in items.indexed)
        Rect.fromCenter(
          center: p,
          width: j == items.length - 1 ? _addSize.width : _itemSize.width,
          height: j == items.length - 1 ? _addSize.height : _itemSize.height,
        ),
  ];
}

class _MapLayout {
  _MapLayout(List<PrepMapBranch> map) {
    final n = math.max(map.length, 1);
    final sector = 2 * math.pi / n;
    // Větve tak daleko, aby se vešly vedle sebe.
    final r1 = math.max(200.0, n * (_branchSize.width + 30) / (2 * math.pi));
    final raw = <Offset>[];
    Offset at(double r, double angle) =>
        Offset(math.cos(angle) * r, math.sin(angle) * r);
    // Obsazená místa – každá další bublina se posouvá od středu, dokud
    // nic nepřekrývá (mezera 12 px).
    final taken = <Rect>[
      Rect.fromCenter(
        center: Offset.zero,
        width: _centerSize.width + 24,
        height: _centerSize.height + 24,
      ),
    ];
    Rect box(Offset c, Size size) => Rect.fromCenter(
      center: c,
      width: size.width + 12,
      height: size.height + 12,
    );
    for (var i = 0; i < map.length; i++) {
      final c = at(r1, -math.pi / 2 + sector * i);
      raw.add(c);
      taken.add(box(c, _branchSize));
    }
    Offset free(Offset wanted, Size size) {
      final dir = wanted.distance == 0
          ? const Offset(0, 1)
          : wanted / wanted.distance;
      var p = wanted;
      for (var k = 0; k < 400; k++) {
        final r = box(p, size);
        if (!taken.any((t) => t.overlaps(r))) break;
        p += dir * 8;
      }
      taken.add(box(p, size));
      return p;
    }

    for (final (i, b) in map.indexed) {
      final a = -math.pi / 2 + sector * i;
      final items = <Offset>[];
      // Myšlenky v řadách (obloucích) – kolik se do výseče vejde.
      var placed = 0;
      var row = 0;
      final count = b.items.length + 1; // + tlačítko „přidat“
      // První řada hned za nadpisem – vodorovně je potřeba víc místa
      // (bubliny jsou širší než vyšší), svisle méně.
      final gap =
          math.cos(a).abs() * (_branchSize.width + _itemSize.width) / 2 +
          math.sin(a).abs() * (_branchSize.height + _itemSize.height) / 2 +
          26;
      // Odstup řad ve směru větve, aby se obdélníky nepřekrývaly.
      final c = math.cos(a).abs(), sn = math.sin(a).abs();
      final rowStep = math.min(
        c < 0.01 ? double.infinity : (_itemSize.width + 14) / c,
        sn < 0.01 ? double.infinity : (_itemSize.height + 14) / sn,
      );
      while (placed < count) {
        final r = r1 + gap + row * rowStep;
        final fit = math.max(
          1,
          (r * sector * 0.92 / (_itemSize.width + 14)).floor(),
        );
        final inRow = math.min(fit, count - placed);
        final step = (_itemSize.width + 14) / r;
        for (var j = 0; j < inRow; j++) {
          final last = placed + j == count - 1;
          items.add(
            free(
              at(r, a + (j - (inRow - 1) / 2) * step),
              last ? _addSize : _itemSize,
            ),
          );
        }
        placed += inRow;
        row++;
      }
      itemsRaw.add(items);
    }
    // Posunout vše do kladných souřadnic.
    var minX = -_centerSize.width / 2, minY = -_centerSize.height / 2;
    var maxX = -minX, maxY = -minY;
    for (final p in [...raw, for (final l in itemsRaw) ...l]) {
      minX = math.min(minX, p.dx - _itemSize.width / 2);
      minY = math.min(minY, p.dy - _itemSize.height / 2);
      maxX = math.max(maxX, p.dx + _itemSize.width / 2);
      maxY = math.max(maxY, p.dy + _itemSize.height / 2);
    }
    const margin = 40.0;
    final shift = Offset(margin - minX, margin - minY);
    size = Size(maxX - minX + 2 * margin, maxY - minY + 2 * margin);
    center = shift;
    branches = [for (final p in raw) p + shift];
    for (final (i, l) in itemsRaw.indexed) {
      itemsRaw[i] = [for (final p in l) p + shift];
    }
  }

  late final Size size;
  late final Offset center;
  late final List<Offset> branches;

  /// U každé větve místa myšlenek; poslední je tlačítko „přidat“.
  final itemsRaw = <List<Offset>>[];
}

class _MapLines extends CustomPainter {
  _MapLines(this.layout, this.map, this.faded);

  final _MapLayout layout;
  final List<PrepMapBranch> map;

  /// Větve mimo hledání (slabší čáry).
  final Set<int> faded;

  @override
  void paint(Canvas canvas, Size size) {
    void curve(Offset a, Offset b, Color color, double width) {
      final mid = Offset.lerp(a, b, 0.5)!;
      // Mírný oblouk: kontrolní bod posunutý kolmo.
      final d = b - a;
      final normal = Offset(-d.dy, d.dx) * 0.08;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx + normal.dx, mid.dy + normal.dy, b.dx, b.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final (i, b) in map.indexed) {
      final alpha = faded.contains(i) ? 0.15 : 0.7;
      final color = _mapColor(b.color).withValues(alpha: alpha);
      curve(layout.center, layout.branches[i], color, 4);
      final items = layout.itemsRaw[i];
      for (final (j, p) in items.indexed) {
        final add = j == items.length - 1;
        curve(
          layout.branches[i],
          p,
          color.withValues(alpha: alpha * (add ? 0.4 : 0.8)),
          add ? 1.5 : 2.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MapLines old) => true;
}

/// Myšlenková mapa: hlavní myšlenka uprostřed, kolem ní nadpisy (Téma,
/// Texty, Co si odnést…) a k nim vlastní myšlenky. Jde v ní hledat, ukázat
/// jako přehled (shrnutí) a převést do osnovy přípravy.
class PrepMapScreen extends ConsumerStatefulWidget {
  const PrepMapScreen({super.key, required this.prepId, this.beside = false});

  final int prepId;
  final bool beside;

  @override
  ConsumerState<PrepMapScreen> createState() => _PrepMapScreenState();
}

class _PrepMapScreenState extends ConsumerState<PrepMapScreen> {
  final _view = TransformationController();
  bool _fitted = false;
  bool _whole = false;
  bool _list = false;
  bool _searching = false;
  String _query = '';

  int get prepId => widget.prepId;
  PrepController get _c => ref.read(prepProvider.notifier);

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  List<PrepMapBranch> _map() =>
      prepMapOf(_c.byId(prepId)!, label: (p) => passageLabel(ref, p));

  void _save(List<PrepMapBranch> map) => _c.setMap(prepId, map);

  bool _matches(String text) =>
      _query.isNotEmpty && foldCzech(text).contains(foldCzech(_query));

  /// Vycentrovat a zmenšit mapu na obrazovku. Bez [whole] se nezmenší
  /// pod čitelnou velikost – na telefonu je pak střed uprostřed a zbytek
  /// se posouvá prstem.
  void _fit(Size viewport, _MapLayout layout, {bool whole = false}) {
    final canvas = layout.size;
    final all = math.min(
      viewport.width / canvas.width,
      viewport.height / canvas.height,
    );
    final s = all.clamp(whole ? 0.25 : 0.62, 1.0);
    final focus = s > all
        ? layout.center
        : Offset(canvas.width / 2, canvas.height / 2);
    final dx = viewport.width / 2 - focus.dx * s;
    final dy = viewport.height / 2 - focus.dy * s;
    _view.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  // --- Úpravy ---------------------------------------------------------------

  Future<String?> _ask({
    required String title,
    String initial = '',
    String hint = '',
    List<Widget> Function(BuildContext, TextEditingController)? extra,
  }) async {
    final text = TextEditingController(text: initial);
    final v = await showAppSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(c).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 10),
            TextField(
              controller: text,
              autofocus: true,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: hint,
                hintMaxLines: 2,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...?extra?.call(c, text),
                FilledButton(
                  onPressed: () => Navigator.of(c).pop(text.text.trim()),
                  child: const Text(S.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    // Neuvolňovat hned – list se ještě zavírá a pole by sáhlo na
    // uvolněný controller.
    Future<void>.delayed(const Duration(seconds: 1), text.dispose);
    return v;
  }

  Future<void> _editCenter() async {
    final prep = _c.byId(prepId);
    if (prep == null) return;
    final v = await _ask(
      title: S.prepIdeaMain,
      initial: prep.idea,
      hint: S.prepIdeaMainHint,
    );
    if (v == null) return;
    final now = _c.byId(prepId)!;
    _c.update(now.copyWith(idea: v));
  }

  Future<void> _addItem(int branch) async {
    final b = _map()[branch];
    final v = await _ask(
      title: b.title,
      hint: prepMapHint(b.title).isEmpty
          ? S.prepMapItemHint
          : prepMapHint(b.title),
    );
    if (v == null || v.isEmpty) return;
    final map = [..._map()];
    map[branch] = map[branch].copyWith(items: [...map[branch].items, v]);
    _save(map);
  }

  Future<void> _editBranch(int branch) async {
    final b = _map()[branch];
    final action = await showAppSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(b.title, style: Theme.of(c).textTheme.titleLarge),
            ),
            if (prepMapHint(b.title).isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  prepMapHint(b.title),
                  style: Theme.of(c).textTheme.bodySmall,
                ),
              ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text(S.prepMapAddItem),
              onTap: () => Navigator.of(c).pop('add'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text(S.prepMapRename),
              onTap: () => Navigator.of(c).pop('rename'),
            ),
            ListTile(
              leading: Icon(Icons.circle, color: _mapColor(b.color + 1)),
              title: const Text(S.prepMapColor),
              onTap: () => Navigator.of(c).pop('color'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text(S.prepMapDeleteBranch),
              onTap: () => Navigator.of(c).pop('delete'),
            ),
          ],
        ),
      ),
    );
    final map = [..._map()];
    switch (action) {
      case 'add':
        await _addItem(branch);
      case 'rename':
        final v = await _ask(title: S.prepMapRename, initial: b.title);
        if (v != null && v.isNotEmpty) {
          map[branch] = b.copyWith(title: v);
          _save(map);
        }
      case 'color':
        map[branch] = b.copyWith(color: (b.color + 1) % _mapColors.length);
        _save(map);
      case 'delete':
        map.removeAt(branch);
        _save(map);
    }
  }

  Future<void> _addBranch() async {
    final v = await _ask(title: S.prepMapNewBranch, hint: S.prepMapBranchHint);
    if (v == null || v.isEmpty) return;
    final map = _map();
    _save([...map, PrepMapBranch(v, color: map.length)]);
  }

  Future<void> _editItem(int branch, int item) async {
    final b = _map()[branch];
    final books = ref.read(booksProvider);
    final old = b.items[item];
    String? action;
    final v = await _ask(
      title: b.title,
      initial: old,
      extra: (c, text) {
        final passage = parsePassageInput(old, books);
        return [
          if (passage != null) ...[
            OutlinedButton.icon(
              icon: const Icon(Icons.chrome_reader_mode_outlined, size: 18),
              label: const Text(S.treeRead),
              onPressed: () {
                action = 'read';
                Navigator.of(c).pop();
              },
            ),
          ],
          OutlinedButton.icon(
            icon: const Icon(Icons.psychology_alt_outlined, size: 18),
            label: const Text(S.prepMapFindVerses),
            onPressed: () {
              action = 'verses';
              Navigator.of(c).pop();
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.playlist_add, size: 18),
            label: const Text(S.prepAddToPrep),
            onPressed: () {
              action = 'prep';
              Navigator.of(c).pop();
            },
          ),
          if (_map().length > 1)
            OutlinedButton.icon(
              icon: const Icon(Icons.drive_file_move_outline, size: 18),
              label: const Text(S.prepMapMove),
              onPressed: () {
                action = 'move';
                Navigator.of(c).pop();
              },
            ),
          IconButton(
            tooltip: S.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              action = 'delete';
              Navigator.of(c).pop();
            },
          ),
        ];
      },
    );
    if (!mounted) return;
    final map = [..._map()];
    final items = [...map[branch].items];
    if (item >= items.length) return;
    if (v != null && v != old) {
      v.isEmpty ? items.removeAt(item) : items[item] = v;
      map[branch] = map[branch].copyWith(items: items);
      _save(map);
      return;
    }
    switch (action) {
      case 'delete':
        items.removeAt(item);
        map[branch] = map[branch].copyWith(items: items);
        _save(map);
      case 'read':
        openReaderAt(context, ref, parsePassageInput(old, books)!.start);
      case 'verses':
        await _findVerses(old, branch);
      case 'prep':
        _toPrep(old, b.title);
      case 'move':
        final to = await showAppSheet<int>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    S.prepMapMoveTo,
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                ),
                for (final (i, other) in map.indexed)
                  if (i != branch)
                    ListTile(
                      leading: Icon(
                        Icons.circle,
                        color: _mapColor(other.color),
                      ),
                      title: Text(other.title),
                      onTap: () => Navigator.of(c).pop(i),
                    ),
              ],
            ),
          ),
        );
        if (to == null || !mounted) return;
        items.removeAt(item);
        map[branch] = map[branch].copyWith(items: items);
        map[to] = map[to].copyWith(items: [...map[to].items, old]);
        _save(map);
    }
  }

  /// Myšlenku do přípravy: místo z Bible jako verš, jinak jako poznámka.
  void _toPrep(String text, String branchTitle) {
    final passage = parsePassageInput(text, ref.read(booksProvider));
    _c.addBlock(
      prepId,
      passage == null ? PrepBlockKind.note : PrepBlockKind.verse,
      passage: passage,
      text: passage == null ? text : '',
    );
    _added(context);
  }

  /// Verše k myšlence (hledání podle smyslu, offline). Vybraný verš se
  /// přidá do větve „Texty“.
  Future<void> _findVerses(String text, int fromBranch) => showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SizedBox(
      height: MediaQuery.sizeOf(c).height * 0.8,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(S.prepMapFindVerses, style: Theme.of(c).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(text, style: Theme.of(c).textTheme.bodySmall),
          ThoughtResults(
            text: text,
            onAdd: (p) {
              final map = [..._map()];
              var t = map.indexWhere((b) => b.title == 'Texty');
              if (t < 0) {
                map.add(PrepMapBranch('Texty', color: map.length));
                t = map.length - 1;
              }
              map[t] = map[t].copyWith(
                items: [...map[t].items, passageLabel(ref, p)],
              );
              _save(map);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(S.prepMapAddedVerse),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    ),
  );

  /// Celou mapu do osnovy: každá větev bod, myšlenky pod ním (místa
  /// z Bible jako verše).
  Future<void> _toOutline() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text(S.prepMapToOutline),
        content: const Text(S.prepMapToOutlineAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text(S.prepMapToOutline),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final prep = _c.byId(prepId)!;
    final books = ref.read(booksProvider);
    var id = DateTime.now().millisecondsSinceEpoch;
    final taken = {for (final b in prep.blocks) b.id};
    int next() {
      while (taken.contains(id)) {
        id++;
      }
      taken.add(id);
      return id;
    }

    final blocks = <PrepBlock>[];
    for (final b in prep.map) {
      final items = [
        for (final i in b.items)
          if (i.trim().isNotEmpty) i.trim(),
      ];
      if (items.isEmpty) continue;
      blocks.add(
        PrepBlock(id: next(), kind: PrepBlockKind.heading, text: b.title),
      );
      for (final i in items) {
        final p = parsePassageInput(i, books);
        blocks.add(
          p == null
              ? PrepBlock(id: next(), kind: PrepBlockKind.note, text: i)
              : PrepBlock(id: next(), kind: PrepBlockKind.verse, passage: p),
        );
      }
    }
    _c.update(prep.copyWith(blocks: [...prep.blocks, ...blocks]));
    if (mounted) _added(context);
  }

  /// Hledat v myšlenkových mapách ostatních příprav.
  Future<void> _searchAll() => showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) {
      final q = foldCzech(_query);
      final hits = <(Prep, String, String)>[];
      for (final p in ref.read(prepProvider)) {
        if (foldCzech(p.idea).contains(q) && p.idea.isNotEmpty) {
          hits.add((p, S.prepIdeaMain, p.idea));
        }
        for (final b in p.map) {
          for (final i in b.items) {
            if (foldCzech(i).contains(q)) hits.add((p, b.title, i));
          }
        }
      }
      return SizedBox(
        height: MediaQuery.sizeOf(c).height * 0.7,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                '${S.prepMapSearchAll}: „$_query“',
                style: Theme.of(c).textTheme.titleLarge,
              ),
            ),
            if (hits.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(S.prepMapNoHits),
              ),
            for (final (p, branch, text) in hits)
              ListTile(
                title: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${p.title.isEmpty ? S.prepUntitled : p.title} · $branch',
                ),
                onTap: () {
                  Navigator.of(c).pop();
                  if (p.id != prepId) openPrepMap(context, p.id);
                },
              ),
          ],
        ),
      );
    },
  );

  // --- Zobrazení ------------------------------------------------------------

  Widget _bubble({
    required Size size,
    required Widget child,
    required Color color,
    required VoidCallback onTap,
    bool filled = false,
    bool hit = false,
    bool faded = false,
    double radius = 18,
    String? tooltip,
  }) {
    final palette = AppPalette.of(context);
    final box = AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: faded ? 0.25 : 1,
      child: Material(
        color: filled ? color : palette.card,
        elevation: hit ? 6 : 1,
        shadowColor: hit ? palette.gold : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: hit ? palette.gold : color.withValues(alpha: 0.7),
            width: hit ? 3 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: SizedBox.fromSize(
            size: size,
            // Text nikdy nepřeteče přes okraj bubliny (ani při větším
            // písmu v systému).
            child: ClipRect(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? box : Tooltip(message: tooltip, child: box);
  }

  Widget _positioned(Offset at, Size size, Widget child) => Positioned(
    left: at.dx - size.width / 2,
    top: at.dy - size.height / 2,
    child: child,
  );

  Widget _canvas(Prep prep, List<PrepMapBranch> map) {
    final theme = Theme.of(context);
    final layout = _MapLayout(map);
    final searching = _query.isNotEmpty;
    final faded = <int>{
      if (searching)
        for (final (i, b) in map.indexed)
          if (!_matches(b.title) && !b.items.any(_matches)) i,
    };
    final children = <Widget>[
      Positioned.fill(
        child: CustomPaint(painter: _MapLines(layout, map, faded)),
      ),
      _positioned(
        layout.center,
        _centerSize,
        _bubble(
          size: _centerSize,
          color: AppPalette.of(context).gold,
          filled: true,
          radius: 55,
          hit: _matches(prep.idea),
          faded: searching && !_matches(prep.idea),
          onTap: _editCenter,
          child: Text(
            prep.idea.trim().isEmpty ? S.prepMapCenterHint : prep.idea.trim(),
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ),
      ),
    ];
    for (final (i, b) in map.indexed) {
      final color = _mapColor(b.color);
      children.add(
        _positioned(
          layout.branches[i],
          _branchSize,
          _bubble(
            size: _branchSize,
            color: color,
            filled: true,
            hit: _matches(b.title),
            faded: faded.contains(i),
            onTap: () => _editBranch(i),
            child: Text(
              b.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
          ),
        ),
      );
      final places = layout.itemsRaw[i];
      for (final (j, item) in b.items.indexed) {
        children.add(
          _positioned(
            places[j],
            _itemSize,
            _bubble(
              size: _itemSize,
              color: color,
              hit: _matches(item),
              faded: searching && !_matches(item),
              onTap: () => _editItem(i, j),
              child: Text(
                item,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.2),
              ),
            ),
          ),
        );
      }
      children.add(
        _positioned(
          places.last,
          _addSize,
          _bubble(
            size: _addSize,
            color: color,
            radius: 22,
            faded: searching,
            tooltip: '${S.prepMapAddItem}: ${b.title}',
            onTap: () => _addItem(i),
            child: Icon(Icons.add, size: 20, color: color),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        if (!_fitted) {
          _fitted = true;
          _fit(c.biggest, layout, whole: _whole);
          _whole = false;
        }
        return InteractiveViewer(
          transformationController: _view,
          constrained: false,
          minScale: 0.25,
          maxScale: 2.5,
          boundaryMargin: const EdgeInsets.all(400),
          child: SizedBox.fromSize(
            size: layout.size,
            child: Stack(children: children),
          ),
        );
      },
    );
  }

  /// Přehled: mapa jako seznam (shrnutí) – nadpisy a pod nimi myšlenky.
  Widget _overview(Prep prep, List<PrepMapBranch> map) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return ReadableWidth(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          InkWell(
            onTap: _editCenter,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.gold.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    S.prepIdeaMain.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    prep.idea.trim().isEmpty
                        ? S.prepMapCenterHint
                        : prep.idea.trim(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (i, b) in map.indexed)
            if (_query.isEmpty || _matches(b.title) || b.items.any(_matches))
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => _editBranch(i),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _mapColor(b.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              b.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: _mapColor(b.color),
                              ),
                            ),
                          ),
                          Text(
                            '${b.items.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final (j, item) in b.items.indexed)
                      if (_query.isEmpty || _matches(item) || _matches(b.title))
                        InkWell(
                          onTap: () => _editItem(i, j),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 6, 0, 2),
                            child: Text(
                              '• $item',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: _matches(item)
                                    ? FontWeight.w800
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: TextButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          prepMapHint(b.title).isEmpty
                              ? S.prepMapAddItem
                              : prepMapHint(b.title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => _addItem(i),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prep = ref.watch(
      prepProvider.select((l) => l.where((p) => p.id == prepId).firstOrNull),
    );
    if (prep == null) return Scaffold(appBar: AppBar());
    final map = prepMapOf(prep, label: (p) => passageLabel(ref, p));
    final hits = _query.isEmpty
        ? 0
        : (_matches(prep.idea) ? 1 : 0) +
              map.fold<int>(
                0,
                (n, b) =>
                    n +
                    (_matches(b.title) ? 1 : 0) +
                    b.items.where(_matches).length,
              );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.beside,
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: S.prepMapSearchHint,
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _query = v.trim()),
              )
            : const Text(S.prepMap),
        actions: [
          IconButton(
            tooltip: _searching ? S.close : S.prepMapSearch,
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
          if (!_searching) _UndoRedo(prepId: prepId),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'copy':
                  await Clipboard.setData(
                    ClipboardData(text: prepMapSummary(prep)),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(S.copied),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                case 'outline':
                  await _toOutline();
                case 'fit':
                  setState(() {
                    _whole = true;
                    _fitted = false;
                  });
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'outline',
                child: ListTile(
                  leading: Icon(Icons.format_list_numbered),
                  title: Text(S.prepMapToOutline),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(Icons.copy),
                  title: Text(S.prepMapCopy),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'fit',
                child: ListTile(
                  leading: Icon(Icons.fit_screen_outlined),
                  title: Text(S.prepMapFit),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          if (widget.beside) const _CloseBeside(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        icon: const Icon(Icons.add),
        label: const Text(S.prepMapNewBranch),
        onPressed: _addBranch,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: PillSwitch<bool>(
              options: const [
                PillOption(false, S.prepMap, icon: Icons.bubble_chart_outlined),
                PillOption(true, S.prepMapOverview, icon: Icons.notes),
              ],
              value: _list,
              onChanged: (v) => setState(() => _list = v),
            ),
          ),
          if (_query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      S.prepMapHits(hits),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: _searchAll,
                    child: const Text(S.prepMapSearchAll),
                  ),
                ],
              ),
            ),
          Expanded(child: _list ? _overview(prep, map) : _canvas(prep, map)),
        ],
      ),
    );
  }
}
