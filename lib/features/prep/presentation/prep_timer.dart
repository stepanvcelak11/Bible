part of 'prep_screen.dart';

final _timedStep = RegExp(r'^(\d+)\s*min\s*·\s*(.+)$');

/// Má osnova u bodů čas („2 min · Čtení…“)? Pak jde projít s časovačem.
bool prepOutlineTimed(List<(String, String)> items) =>
    items.isNotEmpty && items.every((e) => _timedStep.hasMatch(e.$1));

/// Projde osnovu s časem krok za krokem: odpočet, nápověda a poznámky.
/// Na konci se body s poznámkami vloží do přípravy.
Future<void> openPrepTimer(
  BuildContext context, {
  required int prepId,
  required String title,
  required List<(String, String)> items,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => PrepTimerScreen(prepId: prepId, title: title, items: items),
  ),
);

class PrepTimerScreen extends ConsumerStatefulWidget {
  const PrepTimerScreen({
    super.key,
    required this.prepId,
    required this.title,
    required this.items,
  });

  final int prepId;
  final String title;
  final List<(String, String)> items;

  @override
  ConsumerState<PrepTimerScreen> createState() => _PrepTimerScreenState();
}

class _PrepTimerScreenState extends ConsumerState<PrepTimerScreen> {
  late final List<({String name, int seconds, String hint})> _steps = [
    for (final (t, hint) in widget.items)
      if (_timedStep.firstMatch(t) case final m?)
        (
          name: m.group(2)!.trim(),
          seconds: int.parse(m.group(1)!) * 60,
          hint: hint,
        ),
  ];
  late final _notes = [for (final _ in _steps) TextEditingController()];
  int _index = 0;
  int _left = 0;
  bool _running = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _left = _steps.first.seconds;
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _notes) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    if (_left == 0) _left = _steps[_index].seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= 1) {
        _timer?.cancel();
        HapticFeedback.mediumImpact();
        setState(() {
          _left = 0;
          _running = false;
        });
        return;
      }
      setState(() => _left--);
    });
    setState(() => _running = true);
  }

  void _go(int index) {
    _timer?.cancel();
    final keep = _running;
    setState(() {
      _index = index;
      _left = _steps[index].seconds;
      _running = false;
    });
    if (keep) _toggle();
  }

  void _save() {
    final c = ref.read(prepProvider.notifier);
    for (final (i, s) in _steps.indexed) {
      final b = c.addBlock(
        widget.prepId,
        PrepBlockKind.heading,
        text: s.name,
        hint: s.hint,
      );
      final note = _notes[i].text.trim();
      if (note.isNotEmpty) c.updateBlock(widget.prepId, b.copyWith(body: note));
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(S.prepTimerSaved),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final step = _steps[_index];
    final last = _index == _steps.length - 1;
    final total = _steps.fold<int>(0, (a, s) => a + s.seconds);
    final done =
        _steps.take(_index).fold<int>(0, (a, s) => a + s.seconds) +
        step.seconds -
        _left;
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.prepTimerTitle),
        actions: [
          TextButton(onPressed: _save, child: const Text(S.prepTimerSave)),
        ],
      ),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              widget.title,
              style: theme.textTheme.titleSmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final (i, s) in _steps.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Tooltip(
                        message: s.name,
                        child: InkWell(
                          onTap: () => _go(i),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: i <= _index
                                  ? theme.colorScheme.primary
                                  : palette.muted.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${S.prepTimerStep(_index + 1, _steps.length)} · '
              '${S.prepTimerTotal(_clock(total - done))}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.muted,
              ),
            ),
            const SizedBox(height: 18),
            Text(step.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              step.hint,
              style: theme.textTheme.bodyLarge?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 22),
            Center(
              child: Semantics(
                label: S.prepTimerLeft(_clock(_left)),
                child: SizedBox(
                  width: 170,
                  height: 170,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: step.seconds == 0 ? 0 : _left / step.seconds,
                        strokeWidth: 8,
                        backgroundColor: palette.muted.withValues(alpha: 0.15),
                      ),
                      Center(
                        child: Text(
                          _left == 0 ? S.prepTimerDone : _clock(_left),
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: S.prepTimerPrev,
                  onPressed: _index == 0 ? null : () => _go(_index - 1),
                  icon: const Icon(Icons.skip_previous),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _toggle,
                  icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                  label: Text(_running ? S.prepTimerPause : S.prepTimerStart),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: S.prepTimerNext,
                  onPressed: last ? null : () => _go(_index + 1),
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              key: ValueKey(_index),
              controller: _notes[_index],
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: S.prepTimerNotes,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            if (last)
              FilledButton.tonalIcon(
                onPressed: _save,
                icon: const Icon(Icons.playlist_add_check),
                label: const Text(S.prepTimerSave),
              )
            else
              FilledButton.tonalIcon(
                onPressed: () => _go(_index + 1),
                icon: const Icon(Icons.arrow_forward),
                label: Text(S.prepTimerNextName(_steps[_index + 1].name)),
              ),
          ],
        ),
      ),
    );
  }
}
