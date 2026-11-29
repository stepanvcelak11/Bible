part of 'prep_screen.dart';

// --- Délka kázání: počet slov a odhad času ----------------------------------

/// Tempo řeči (slov za minutu) pro odhad délky.
class PrepPace extends Notifier<int> {
  @override
  int build() => ref.read(appPreferencesProvider).prepWordsPerMinute;

  void set(int wpm) {
    state = wpm;
    ref.read(appPreferencesProvider).setPrepWordsPerMinute(wpm);
  }
}

final prepPaceProvider = NotifierProvider<PrepPace, int>(PrepPace.new);

final _wordSplit = RegExp(r'\s+');

int _countWords(String s) =>
    s.split(_wordSplit).where((w) => w.isNotEmpty).length;

/// Vlastní slova bloku (bod: název + co v něm chci říct; jinak text).
int _ownWords(PrepBlock b) => _countWords('${b.text} ${b.body}');

/// Kolik slov má biblický text bloku (v překladu, který se bude číst).
final _verseWordsProvider = FutureProvider.autoDispose
    .family<int, (String, Passage)>((ref, key) async {
      final verses = await ref.watch(passageTextProvider(key).future);
      return verses.fold<int>(0, (n, v) => n + _countWords(v.text));
    });

/// (vlastní slova, slova čtených veršů) pro bloky.
(int, int) _wordsOf(WidgetRef ref, Iterable<PrepBlock> blocks) {
  var own = 0;
  var bible = 0;
  for (final b in blocks) {
    own += _ownWords(b);
    if (b.passage case final p?) {
      // Čte se první vybraný překlad (jinak hlavní).
      final tid = prepTranslations(ref, b).first.id;
      bible += ref.watch(_verseWordsProvider((tid, p))).value ?? 0;
    }
  }
  return (own, bible);
}

String _formatNumber(int n) {
  final s = '$n';
  if (s.length <= 3) return s;
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(' ');
    out.write(s[i]);
  }
  return out.toString();
}

/// Odhad v minutách: vlastní slova tempem řeči, Bible o něco pomaleji
/// (čte se zřetelně).
int _estimateMinutes(int own, int bible, int wpm) =>
    ((own / wpm) + (bible / (wpm * 0.85))).ceil();

/// Karta „Délka“ v hlavičce přípravy: slova vlastního textu, slova
/// čtené Bible a odhad času. Klepnutím se nastaví tempo řeči.
class _PrepLength extends ConsumerWidget {
  const _PrepLength({required this.prep});

  final Prep prep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final wpm = ref.watch(prepPaceProvider);
    final (own, bible) = _wordsOf(ref, prep.blocks);
    final ownTotal = own + _countWords(prep.title);
    final minutes = _estimateMinutes(ownTotal, bible, wpm);
    Widget figure(String value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: palette.gold,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: palette.muted),
        ),
      ],
    );
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pickPace(context, ref),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 22,
                  runSpacing: 8,
                  children: [
                    figure(_formatNumber(ownTotal), S.prepLengthOwn),
                    figure(_formatNumber(bible), S.prepLengthBible),
                    figure('≈ $minutes min', S.prepLengthPace(wpm)),
                  ],
                ),
              ),
              Icon(Icons.speed, color: palette.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Malý údaj u bodu osnovy: kolik slov a minut má bod i s bloky pod ním.
class _SectionLength extends ConsumerWidget {
  const _SectionLength({required this.prepId, required this.headingId});

  final int prepId;
  final int headingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(
      prepProvider.select(
        (l) =>
            l.where((p) => p.id == prepId).firstOrNull?.blocks ??
            const <PrepBlock>[],
      ),
    );
    final start = blocks.indexWhere((b) => b.id == headingId);
    if (start < 0) return const SizedBox.shrink();
    var end = start + 1;
    while (end < blocks.length && blocks[end].kind != PrepBlockKind.heading) {
      end++;
    }
    final (own, bible) = _wordsOf(ref, blocks.sublist(start, end));
    if (own + bible == 0) return const SizedBox.shrink();
    final minutes = _estimateMinutes(own, bible, ref.watch(prepPaceProvider));
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 12),
      child: Text(
        S.prepSectionLength(own, bible, minutes),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: AppPalette.of(context).muted),
      ),
    );
  }
}

Future<void> _pickPace(BuildContext context, WidgetRef ref) async {
  final current = ref.read(prepPaceProvider);
  final v = await showAppSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.prepPaceTitle, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(S.prepPaceIntro, style: Theme.of(c).textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final (wpm, label) in S.prepPaces)
              ListTile(
                leading: Icon(
                  wpm == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppPalette.of(c).gold,
                ),
                title: Text(label),
                subtitle: Text(S.prepPaceWpm(wpm)),
                onTap: () => Navigator.of(c).pop(wpm),
              ),
          ],
        ),
      ),
    ),
  );
  if (v != null) ref.read(prepPaceProvider.notifier).set(v);
}
