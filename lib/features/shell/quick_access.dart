import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings_cs.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../prep/application/prep_controller.dart';
import '../prep/presentation/prep_screen.dart';
import 'home_shell.dart';

// --- Uložená rozložení -----------------------------------------------------------

/// Uložené rozložení obrazovky: co je kde otevřené (např. příprava kázání
/// vlevo, Bible vpravo). Jedním klepnutím se obnoví.
@immutable
class Workspace {
  const Workspace({
    required this.name,
    required this.split,
    required this.tab,
    required this.companion,
    this.swapped = false,
    this.ratio = 0.5,
    this.prepId,
  });

  final String name;
  final bool split;
  final AppTab tab;

  /// Co je vedle (v rozdělené obrazovce).
  final AppTab companion;
  final bool swapped;
  final double ratio;

  /// Otevřená příprava (v hlavním panelu).
  final int? prepId;

  Map<String, Object?> toJson() => {
    'name': name,
    'split': split,
    'tab': tab.name,
    'side': companion.name,
    if (swapped) 'swap': true,
    'ratio': ratio,
    'prep': ?prepId,
  };

  static Workspace? fromJson(Object? json) {
    if (json is! Map || json['name'] is! String) return null;
    AppTab tab(Object? n, AppTab fallback) =>
        AppTab.values.where((t) => t.name == n).firstOrNull ?? fallback;
    return Workspace(
      name: json['name'] as String,
      split: json['split'] == true,
      tab: tab(json['tab'], AppTab.study),
      companion: tab(json['side'], AppTab.bible),
      swapped: json['swap'] == true,
      ratio: switch (json['ratio']) {
        final num r => r.toDouble().clamp(0.3, 0.7),
        _ => 0.5,
      },
      prepId: json['prep'] is int ? json['prep'] as int : null,
    );
  }
}

class WorkspacesController extends Notifier<List<Workspace>> {
  @override
  List<Workspace> build() => [
    for (final s in ref.read(appPreferencesProvider).workspaces) ?_decode(s),
  ];

  static Workspace? _decode(String s) {
    try {
      return Workspace.fromJson(jsonDecode(s));
    } on FormatException {
      return null;
    }
  }

  void _set(List<Workspace> list) {
    state = list;
    ref.read(appPreferencesProvider).setWorkspaces([
      for (final w in list) jsonEncode(w.toJson()),
    ]);
  }

  /// Uloží (stejný název = přepíše).
  void save(Workspace w) => _set([
    for (final x in state)
      if (x.name != w.name) x,
    w,
  ]);

  void remove(String name) => _set([
    for (final x in state)
      if (x.name != name) x,
  ]);
}

final workspacesProvider =
    NotifierProvider<WorkspacesController, List<Workspace>>(
      WorkspacesController.new,
    );

/// Rozložení, které má hlavní obrazovka obnovit (vyřídí `HomeShell`).
class WorkspaceRequest extends Notifier<Workspace?> {
  @override
  Workspace? build() => null;

  void open(Workspace w) => state = w;
  void done() => state = null;
}

final workspaceRequestProvider = NotifierProvider<WorkspaceRequest, Workspace?>(
  WorkspaceRequest.new,
);

/// Příprava otevřená v editoru (poslední otevřená) – pro uložení
/// rozložení.
class ActivePrep extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? id) => state = id;

  /// Zavřený editor: zapomenout, jen pokud je to pořád ta příprava.
  void clear(int id) {
    if (state == id) state = null;
  }
}

final activePrepProvider = NotifierProvider<ActivePrep, int?>(ActivePrep.new);

/// Zeptá se na název a uloží současné rozložení.
Future<void> saveCurrentWorkspace(BuildContext context, WidgetRef ref) async {
  final prefs = ref.read(appPreferencesProvider);
  final swapped = prefs.splitSwapped;
  final ratio = prefs.splitRatio;
  final prepId = ref.read(activePrepProvider);
  final prep = prepId == null
      ? null
      : ref.read(prepProvider.notifier).byId(prepId);
  final split = ref.read(splitViewProvider);
  final tab = ref.read(shellTabProvider);
  final companion = ref.read(companionTabProvider);
  final suggested = prep != null
      ? (prep.title.isEmpty ? prep.kind.label : prep.title)
      : _tabLabel(tab);
  final text = TextEditingController(
    text: split ? '$suggested + ${_tabLabel(companion)}' : suggested,
  );
  final name = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text(S.workspaceSave),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.workspaceSaveIntro, style: Theme.of(c).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(
            controller: text,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: S.workspaceName,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(c).pop(v),
          ),
        ],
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
  if (name == null || name.trim().isEmpty) return;
  ref
      .read(workspacesProvider.notifier)
      .save(
        Workspace(
          name: name.trim(),
          split: split,
          tab: tab,
          companion: companion,
          swapped: swapped,
          ratio: ratio,
          prepId: prep?.id,
        ),
      );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(S.workspaceSaved),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

String _tabLabel(AppTab t) => switch (t) {
  AppTab.today => S.tabToday,
  AppTab.bible => S.tabBible,
  AppTab.study => S.tabStudy,
  AppTab.search => S.tabSearch,
  AppTab.journal => S.tabJournal,
};

// --- Připnuté položky ----------------------------------------------------------

class PinsController extends Notifier<List<String>> {
  @override
  List<String> build() => ref.read(appPreferencesProvider).pins;

  bool isPinned(String key) => state.contains(key);

  void toggle(String key) {
    state = state.contains(key)
        ? [
            for (final k in state)
              if (k != key) k,
          ]
        : [...state, key];
    ref.read(appPreferencesProvider).setPins(state);
  }
}

final pinsProvider = NotifierProvider<PinsController, List<String>>(
  PinsController.new,
);

String prepPinKey(int id) => 'prep:$id';
String seriesPinKey(String name) => 'series:$name';

/// Tlačítko připnutí na Dnes (do lišty obrazovky).
class PinButton extends ConsumerWidget {
  const PinButton({super.key, required this.pinKey});

  final String pinKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned = ref.watch(pinsProvider).contains(pinKey);
    return IconButton(
      tooltip: pinned ? S.unpinFromToday : S.pinToToday,
      icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
      onPressed: () {
        ref.read(pinsProvider.notifier).toggle(pinKey);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pinned ? S.unpinned : S.pinned),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }
}

// --- Rychlý přístup na obrazovce Dnes -------------------------------------------

/// Uložená rozložení a připnuté položky – jedním klepnutím tam, kde
/// člověk pracuje. Bez nich se sekce neukazuje.
class QuickAccessSection extends ConsumerWidget {
  const QuickAccessSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspaces = ref.watch(workspacesProvider);
    final pins = ref.watch(pinsProvider);
    final preps = ref.watch(prepProvider);
    final items = <Widget>[];
    for (final w in workspaces) {
      items.add(
        _QuickTile(
          icon: w.split
              ? Icons.vertical_split_outlined
              : Icons.dashboard_outlined,
          title: w.name,
          subtitle: S.workspace,
          onTap: () => ref.read(workspaceRequestProvider.notifier).open(w),
          onLongPress: () => _confirmRemove(
            context,
            w.name,
            () => ref.read(workspacesProvider.notifier).remove(w.name),
          ),
        ),
      );
    }
    for (final key in pins) {
      final (kind, value) = (
        key.substring(0, key.indexOf(':')),
        key.substring(key.indexOf(':') + 1),
      );
      switch (kind) {
        case 'prep':
          final prep = preps.where((p) => '${p.id}' == value).firstOrNull;
          if (prep == null) continue;
          items.add(
            _QuickTile(
              icon: Icons.edit_note,
              title: prep.title.isEmpty ? S.prepUntitled : prep.title,
              subtitle: [
                prep.kind.label,
                if (prep.date case final d?) '${d.day}. ${d.month}.',
              ].join(' · '),
              onTap: () => openPrep(context, prep.id),
              onLongPress: () => _confirmRemove(
                context,
                prep.title,
                () => ref.read(pinsProvider.notifier).toggle(key),
              ),
            ),
          );
        case 'series':
          items.add(
            _QuickTile(
              icon: Icons.collections_bookmark_outlined,
              title: value,
              subtitle: S.prepSeries,
              onTap: () => openSeries(context, value),
              onLongPress: () => _confirmRemove(
                context,
                value,
                () => ref.read(pinsProvider.notifier).toggle(key),
              ),
            ),
          );
      }
    }
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              S.quickAccess.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.gold,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: items),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    String name,
    VoidCallback remove,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(name),
        content: const Text(S.quickAccessRemove),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text(S.remove),
          ),
        ],
      ),
    );
    if (ok == true) remove();
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onLongPress,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minWidth: 150, maxWidth: 260),
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: palette.gold),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.muted,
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
