import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/bible_entities.dart';
import '../../../domain/entities/content_entities.dart';
import '../../../domain/services/versification.dart';
import '../../reader/application/reader_state.dart';
import '../../translations/application/translation_controller.dart';

/// Co se táhne do přípravy: biblické místo a k němu případně vlastní text
/// (poznámka z deníku). Verš se do bloku vloží s textem z hlavního
/// překladu, [text] se stane komentářem.
@immutable
class PrepDragItem {
  const PrepDragItem({required this.label, this.passage, this.text = ''});

  /// Popisek pro náhled při tažení (např. „Jan 3,16“).
  final String label;
  final Passage? passage;
  final String text;
}

/// Položka pro verš ve čtečce ([verse] v číslování hlavního překladu).
/// Je-li verš ve výběru, táhne se celý výběr (od prvního do posledního).
PrepDragItem readerDragItem(WidgetRef ref, VerseRef verse) {
  final selection = ref.read(verseSelectionProvider);
  final refs = selection.contains(verse.bookId, verse.chapter, verse.verse)
      ? selection.refs
      : [verse];
  final tid = ref.read(translationControllerProvider).primaryId;
  final first = Versification.toCanonical(refs.first, tid);
  final last = Versification.toCanonical(refs.last, tid);
  final passage = Passage(
    first.bookId,
    first.chapter,
    first.verse,
    last.chapter == first.chapter ? last.verse : first.verse,
  );
  return PrepDragItem(
    label: passage.label(ref.read(bookByIdProvider(passage.bookId)).name),
    passage: passage,
  );
}

/// Položka pro uložené místo (kanonické číslování), např. z deníku.
PrepDragItem savedDragItem(
  WidgetRef ref,
  VerseRef from, {
  int? verseEnd,
  String text = '',
}) {
  final passage = Passage(
    from.bookId,
    from.chapter,
    from.verse,
    verseEnd ?? from.verse,
  );
  return PrepDragItem(
    label: passage.label(ref.read(bookByIdProvider(passage.bookId)).name),
    passage: passage,
    text: text,
  );
}

/// Data tažení. Položka se zjistí až při puštění – u verše ve výběru se
/// tak vezme celý aktuální výběr, i když se mezitím změnil.
class PrepDragData {
  PrepDragData(this._resolve);

  final PrepDragItem Function() _resolve;

  PrepDragItem get item => _resolve();
}

/// Kolik editorů přípravy je otevřených. Jen tehdy se dá z Bible, deníku
/// a hledání táhnout – jinak se podržení chová jako dřív.
class PrepDropTargets extends Notifier<int> {
  @override
  int build() => 0;

  void open() => state++;
  void close() => state = state > 0 ? state - 1 : 0;
}

final prepDropTargetsProvider = NotifierProvider<PrepDropTargets, int>(
  PrepDropTargets.new,
);

/// Právě se něco táhne (editor ukáže místo pro puštění na konci).
class PrepDragging extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final prepDraggingProvider = NotifierProvider<PrepDragging, bool>(
  PrepDragging.new,
);

/// Zdroj tažení do přípravy.
///
/// Prstem: podržet a táhnout (podržení bez pohybu otevře [onHold] – rychlé
/// akce jako dřív). Myší: rovnou táhnout. Když žádná příprava otevřená
/// není, vrátí jen [child].
class PrepDragSource extends ConsumerStatefulWidget {
  const PrepDragSource({
    super.key,
    required this.item,
    required this.child,
    this.onHold,
  });

  final PrepDragItem Function() item;
  final Widget child;

  /// Podržení bez tažení (prstem).
  final ValueChanged<Offset>? onHold;

  /// Je tažení zapnuté? (Pro widgety, které pak vypnou vlastní podržení.)
  static bool enabled(WidgetRef ref) => ref.watch(prepDropTargetsProvider) > 0;

  @override
  ConsumerState<PrepDragSource> createState() => _PrepDragSourceState();
}

class _PrepDragSourceState extends ConsumerState<PrepDragSource> {
  Offset _down = Offset.zero;
  double _moved = 0;

  void _started() {
    _moved = 0;
    ref.read(prepDraggingProvider.notifier).set(true);
  }

  void _ended() => ref.read(prepDraggingProvider.notifier).set(false);

  @override
  Widget build(BuildContext context) {
    if (!PrepDragSource.enabled(ref)) return widget.child;
    final data = PrepDragData(widget.item);
    final feedback = _Feedback(item: widget.item);
    final dimmed = Opacity(opacity: 0.45, child: widget.child);
    return Listener(
      onPointerDown: (e) => _down = e.position,
      child: _TouchDraggable<PrepDragData>(
        data: data,
        rootOverlay: true,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: feedback,
        childWhenDragging: dimmed,
        onDragStarted: () {
          HapticFeedback.mediumImpact();
          _started();
        },
        onDragUpdate: (d) => _moved += d.delta.distance,
        onDragEnd: (_) => _ended(),
        onDraggableCanceled: (_, _) {
          // Podržení bez tažení = rychlé akce jako dřív.
          if (_moved < 14) widget.onHold?.call(_down);
        },
        child: _MouseDraggable<PrepDragData>(
          data: data,
          rootOverlay: true,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: feedback,
          childWhenDragging: dimmed,
          onDragStarted: _started,
          onDragEnd: (_) => _ended(),
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Prstem: podržet a táhnout (posouvání seznamu zůstává).
class _TouchDraggable<T extends Object> extends LongPressDraggable<T> {
  const _TouchDraggable({
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
    super.onDragStarted,
    super.onDragUpdate,
    super.onDraggableCanceled,
    super.onDragEnd,
    super.rootOverlay,
  }) : super(hapticFeedbackOnStart: false);

  @override
  DelayedMultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => DelayedMultiDragGestureRecognizer(
    supportedDevices: const {
      PointerDeviceKind.touch,
      PointerDeviceKind.stylus,
      PointerDeviceKind.invertedStylus,
      PointerDeviceKind.unknown,
    },
  )..onStart = onStart;
}

/// Myší: táhnout rovnou (kolečko posouvá, tažení myší seznam neposouvá).
class _MouseDraggable<T extends Object> extends Draggable<T> {
  const _MouseDraggable({
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
    super.onDragStarted,
    super.onDragEnd,
    super.rootOverlay,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => ImmediateMultiDragGestureRecognizer(
    supportedDevices: const {PointerDeviceKind.mouse},
  )..onStart = onStart;
}

/// Přesouvatelná položka: prstem podržet a táhnout, myší rovnou táhnout.
class DualDraggable<T extends Object> extends StatelessWidget {
  const DualDraggable({
    super.key,
    required this.data,
    required this.feedback,
    required this.child,
    this.onDragStarted,
    this.onDragEnd,
  });

  final T data;
  final Widget feedback;
  final Widget child;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnd;

  @override
  Widget build(BuildContext context) {
    final dimmed = Opacity(opacity: 0.35, child: child);
    return _TouchDraggable<T>(
      data: data,
      rootOverlay: true,
      feedback: feedback,
      childWhenDragging: dimmed,
      onDragStarted: () {
        HapticFeedback.mediumImpact();
        onDragStarted?.call();
      },
      onDragEnd: (_) => onDragEnd?.call(),
      child: _MouseDraggable<T>(
        data: data,
        rootOverlay: true,
        feedback: feedback,
        childWhenDragging: dimmed,
        onDragStarted: onDragStarted,
        onDragEnd: (_) => onDragEnd?.call(),
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: child),
      ),
    );
  }
}

/// Náhled pod prstem: kartička s odkazem a začátkem textu.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.item});

  final PrepDragItem Function() item;

  @override
  Widget build(BuildContext context) {
    final i = item();
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    // Kartička nad prstem a vlevo od něj, aby nebyla schovaná pod ním.
    return Transform.translate(
      offset: const Offset(-24, -72),
      child: Material(
        elevation: 8,
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 14, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      size: 16,
                      color: palette.gold,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        i.label,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: palette.gold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (i.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      i.text.replaceAll('\n', ' '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    S.prepDragHint,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.muted,
                    ),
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

/// Posune seznam, když je prst při tažení u horního nebo dolního okraje.
void prepEdgeScroll(BuildContext context, Offset global) {
  final scrollable = Scrollable.maybeOf(context);
  final box = scrollable?.context.findRenderObject();
  if (scrollable == null || box is! RenderBox || !box.hasSize) return;
  final y = box.globalToLocal(global).dy;
  const edge = 64.0;
  final h = box.size.height;
  final d = y < edge
      ? -(edge - y) / 2.5
      : y > h - edge
      ? (y - (h - edge)) / 2.5
      : 0.0;
  if (d == 0) return;
  final p = scrollable.position;
  p.jumpTo((p.pixels + d).clamp(p.minScrollExtent, p.maxScrollExtent));
}

/// Místo v editoru, kam jde pustit: ukáže zlatou čáru nad nebo pod
/// blokem podle toho, nad kterou polovinou je prst.
class PrepDropSlot extends StatefulWidget {
  const PrepDropSlot({super.key, required this.onDrop, required this.child});

  /// [after] = pustit za blok (jinak před něj).
  final void Function(PrepDragItem item, {required bool after}) onDrop;
  final Widget child;

  @override
  State<PrepDropSlot> createState() => _PrepDropSlotState();
}

class _PrepDropSlotState extends State<PrepDropSlot> {
  /// null = nic nad blokem; jinak zda pustit za něj.
  bool? _after;

  @override
  Widget build(BuildContext context) {
    final gold = AppPalette.of(context).gold;
    return DragTarget<PrepDragData>(
      onMove: (d) {
        final box = context.findRenderObject();
        if (box is! RenderBox) return;
        final after = box.globalToLocal(d.offset).dy > box.size.height / 2;
        if (after != _after) setState(() => _after = after);
        prepEdgeScroll(context, d.offset);
      },
      onLeave: (_) => setState(() => _after = null),
      onAcceptWithDetails: (d) {
        final after = _after ?? false;
        setState(() => _after = null);
        HapticFeedback.lightImpact();
        widget.onDrop(d.data.item, after: after);
      },
      builder: (context, _, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (_after case final after?)
            Positioned(
              left: 0,
              right: 0,
              top: after ? null : -3,
              bottom: after ? -3 : null,
              child: IgnorePointer(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: gold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Konec editoru: při tažení velké místo „pustit sem“.
class PrepDropEnd extends ConsumerWidget {
  const PrepDropEnd({super.key, required this.onDrop});

  final ValueChanged<PrepDragItem> onDrop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dragging = ref.watch(prepDraggingProvider);
    final palette = AppPalette.of(context);
    return DragTarget<PrepDragData>(
      onMove: (d) => prepEdgeScroll(context, d.offset),
      onAcceptWithDetails: (d) {
        HapticFeedback.lightImpact();
        onDrop(d.data.item);
      },
      builder: (context, candidates, _) {
        final over = candidates.isNotEmpty;
        if (!dragging && !over) return const SizedBox(height: 48);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 88,
          margin: const EdgeInsets.only(top: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.gold.withValues(alpha: over ? 0.18 : 0.07),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: palette.gold.withValues(alpha: over ? 0.9 : 0.4),
              width: over ? 2 : 1,
            ),
          ),
          child: Text(
            S.prepDropEnd,
            style: TextStyle(color: palette.gold, fontWeight: FontWeight.w600),
          ),
        );
      },
    );
  }
}
