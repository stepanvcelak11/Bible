import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings_cs.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_sheet.dart';
import '../../domain/services/citation.dart';
import '../../domain/services/versification.dart';
import '../prayer/application/prayer_controller.dart';
import '../prep/application/prep_controller.dart';
import '../reader/application/reading_position_controller.dart';
import '../translations/application/translation_controller.dart';
import 'quick_access.dart';

/// Kam se rychlý zápis uloží.
enum _Target { note, prayer, idea, bookmark }

/// Rychlé přidání odkudkoli: napíšete a vyberete, kam to patří –
/// poznámka k místu, kde čtete, modlitba, nápad do přípravy, záložka.
Future<void> showQuickAdd(BuildContext context) => showAppSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _QuickAddSheet(),
);

class _QuickAddSheet extends ConsumerStatefulWidget {
  const _QuickAddSheet();

  @override
  ConsumerState<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<_QuickAddSheet> {
  final _text = TextEditingController();
  var _target = _Target.note;

  /// Příprava pro nápad (výchozí: otevřená, jinak naposledy upravená).
  int? _prepId;

  @override
  void initState() {
    super.initState();
    _prepId =
        ref.read(activePrepProvider) ?? ref.read(prepProvider).firstOrNull?.id;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty && _target != _Target.bookmark) return;
    final messenger = ScaffoldMessenger.of(context);
    final position = ref.read(readingPositionProvider);
    final tid = ref.read(translationControllerProvider).primaryId;
    final canonical = Versification.toCanonical(position, tid);
    final String done;
    switch (_target) {
      case _Target.note:
        await ref
            .read(userDataRepositoryProvider)
            .saveNote(ref: canonical, body: text);
        done = S.quickAddedNote;
      case _Target.prayer:
        ref.read(prayerProvider.notifier).add(text);
        done = S.quickAddedPrayer;
      case _Target.idea:
        final id = _prepId;
        if (id == null) return;
        ref
            .read(prepProvider.notifier)
            .addBlock(id, PrepBlockKind.idea, text: text);
        done = S.prepAdded;
      case _Target.bookmark:
        final repo = ref.read(userDataRepositoryProvider);
        // Už tam byla → přepnutím by zmizela; nechat ji.
        if (!await repo.toggleBookmark(canonical)) {
          await repo.toggleBookmark(canonical);
        }
        done = S.quickAddedBookmark;
    }
    HapticFeedback.lightImpact();
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(done), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final position = ref.watch(readingPositionProvider);
    final book = ref.watch(bookByIdProvider(position.bookId));
    final place = Citation.single(book.name, position);
    final preps = ref.watch(prepProvider);
    final needsText = _target != _Target.bookmark;
    return Padding(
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
          Text(S.quickAdd, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (t, icon, label) in [
                (_Target.note, Icons.sticky_note_2_outlined, S.quickNote),
                (
                  _Target.prayer,
                  Icons.volunteer_activism_outlined,
                  S.quickPrayer,
                ),
                if (preps.isNotEmpty)
                  (_Target.idea, Icons.lightbulb_outline, S.quickIdea),
                (
                  _Target.bookmark,
                  Icons.bookmark_add_outlined,
                  S.quickBookmark,
                ),
              ])
                ChoiceChip(
                  avatar: Icon(icon, size: 18),
                  label: Text(label),
                  selected: _target == t,
                  onSelected: (_) => setState(() => _target = t),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Kam přesně: místo čtení / příprava.
          if (_target == _Target.note || _target == _Target.bookmark)
            Text(
              '${S.quickWhere} $place',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          if (_target == _Target.idea)
            DropdownButton<int>(
              isExpanded: true,
              value: preps.any((p) => p.id == _prepId)
                  ? _prepId
                  : preps.first.id,
              items: [
                for (final p in preps.take(20))
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      p.title.isEmpty ? S.prepUntitled : p.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _prepId = v),
            ),
          if (needsText) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: switch (_target) {
                  _Target.prayer => S.quickPrayerHint,
                  _Target.idea => S.quickIdeaHint,
                  _ => S.quickNoteHint,
                },
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(needsText ? S.save : S.quickBookmarkAction),
            ),
          ),
        ],
      ),
    );
  }
}
