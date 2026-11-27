import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/readable_width.dart';
import '../application/ui_visibility.dart';

/// „Co zobrazovat“: každý si vybere, které sekce, karty a nástroje chce
/// vidět. Skryté nikam nezmizí – jde je kdykoli vrátit.
class UiVisibilityScreen extends ConsumerWidget {
  const UiVisibilityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final hidden = ref.watch(hiddenPartsProvider);
    final ctl = ref.read(hiddenPartsProvider.notifier);
    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(title: const Text(S.uiVisibility)),
        body: ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                S.uiVisibilityIntro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.muted,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text(S.uiPresetAll),
                    selected: hidden.isEmpty,
                    onSelected: (_) => ctl.setAll({}),
                  ),
                  ChoiceChip(
                    label: const Text(S.uiPresetSimpler),
                    selected:
                        hidden.length == simplerHidden.length &&
                        hidden.containsAll(simplerHidden),
                    onSelected: (_) => ctl.setAll(simplerHidden),
                  ),
                ],
              ),
            ),
            for (final (title, parts) in uiPartGroups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Text(
                  title.toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.gold,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final p in parts)
                SwitchListTile(
                  dense: true,
                  title: Text(p.label),
                  value: !hidden.contains(p.key),
                  onChanged: (_) => ctl.toggle(p.key),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
