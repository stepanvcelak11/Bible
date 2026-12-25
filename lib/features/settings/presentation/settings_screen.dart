import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui_visibility_screen.dart';
import '../../../core/widgets/ui_zoom.dart';

import '../../prep/application/prep_controller.dart';
import '../../guide/presentation/guide_screen.dart';
import '../../memory/application/memory_controller.dart';
import '../../prayer/application/prayer_controller.dart';
import '../../study/application/course_progress.dart';
import '../../today/application/today_providers.dart';

import 'package:share_plus/share_plus.dart';

import '../../../core/install/install_banner.dart';
import '../../../core/l10n/strings_cs.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_background.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/reader_settings.dart';
import '../../../domain/entities/user_entities.dart';
import '../../reader/presentation/verse_tile.dart';
import '../../study/presentation/study_pack_screen.dart';
import '../../translations/presentation/library_screen.dart';
import '../application/reader_settings_controller.dart';
import '../../../core/widgets/pill_switch.dart';

/// Nastavení: vzhled čtení (s živým náhledem), záloha dat, o aplikaci.
/// Kdy se naposledy ukládala záloha (pro připomenutí v nastavení).
final _lastBackupProvider = Provider.autoDispose<DateTime?>(
  (ref) => ref.watch(appPreferencesProvider).lastBackup,
);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider);
    final ctl = ref.read(readerSettingsProvider.notifier);
    final theme = Theme.of(context);

    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(title: const Text(S.settings)),
        body: ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            const InstallBanner(padding: EdgeInsets.fromLTRB(16, 12, 16, 0)),
            const _Header(S.appearance),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PillSwitch<AppThemeMode>(
                options: const [
                  PillOption(AppThemeMode.system, S.themeSystem),
                  PillOption(AppThemeMode.light, S.themeLight),
                  PillOption(AppThemeMode.sepia, S.themeSepia),
                  PillOption(AppThemeMode.dark, S.themeDark),
                  PillOption(AppThemeMode.candle, S.themeCandle),
                ],
                value: settings.themeMode,
                onChanged: (v) => ctl.setThemeMode(v),
              ),
            ),
            const _Header(S.uiScale),
            const _UiScaleSlider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
              child: Text(S.uiScaleHint, style: theme.textTheme.bodySmall),
            ),
            const _Header(S.accentColor),
            const _AccentPicker(),
            const _Header(S.background),
            const _BackgroundPicker(),
            const _Header(S.readingFont),
            const _FontPicker(),
            // Živý náhled textu.
            Container(
              margin: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              padding: EdgeInsets.symmetric(
                horizontal: settings.horizontalMargin,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    if (settings.showVerseNumbers)
                      verseNumberSpan(context, 1, settings),
                    const TextSpan(text: S.previewText),
                  ],
                ),
                style: verseTextStyle(context, settings),
              ),
            ),
            _SliderTile(
              icon: Icons.format_size,
              label: S.fontSize,
              value: settings.fontSize,
              min: ReaderSettings.minFontSize,
              max: ReaderSettings.maxFontSize,
              divisions: 18,
              display: settings.fontSize.round().toString(),
              onChanged: ctl.setFontSize,
            ),
            _SliderTile(
              icon: Icons.format_line_spacing,
              label: S.lineHeight,
              value: settings.lineHeight,
              min: ReaderSettings.minLineHeight,
              max: ReaderSettings.maxLineHeight,
              divisions: 10,
              display: settings.lineHeight
                  .toStringAsFixed(1)
                  .replaceAll('.', ','),
              onChanged: ctl.setLineHeight,
            ),
            _SliderTile(
              icon: Icons.format_indent_increase,
              label: S.margins,
              value: settings.horizontalMargin,
              min: ReaderSettings.minMargin,
              max: ReaderSettings.maxMargin,
              divisions: 10,
              display: settings.horizontalMargin.round().toString(),
              onChanged: ctl.setMargin,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.format_list_numbered),
              title: const Text(S.showVerseNumbers),
              value: settings.showVerseNumbers,
              onChanged: ctl.setShowVerseNumbers,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.text_fields),
              title: const Text(S.dropCap),
              subtitle: const Text(S.dropCapHint),
              value: settings.dropCap,
              onChanged: ctl.setDropCap,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.draw_outlined),
              title: const Text(S.illustrations),
              subtitle: const Text(S.illustrationsHint),
              value: settings.illustrations,
              onChanged: ctl.setIllustrations,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.select_all),
              title: const Text(S.mouseSelection),
              subtitle: const Text(S.mouseSelectionHint),
              value: ref.watch(mouseSelectionProvider),
              onChanged: ref.read(mouseSelectionProvider.notifier).set,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.lightbulb_outline),
              title: const Text(S.inlineNotes),
              subtitle: const Text(S.inlineNotesHint),
              value: settings.inlineNotes,
              onChanged: ctl.setInlineNotes,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notes),
              title: const Text(S.paragraphMode),
              subtitle: const Text(S.paragraphModeHint),
              value: settings.paragraphMode,
              onChanged: ctl.setParagraphMode,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TextButton(
                  onPressed: ctl.reset,
                  child: const Text(S.resetAppearance),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_customize_outlined),
              title: const Text(S.uiVisibility),
              subtitle: const Text(S.uiVisibilityHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const UiVisibilityScreen(),
                ),
              ),
            ),
            const _Header(S.translations),
            ListTile(
              leading: const Icon(Icons.translate),
              title: const Text(S.manageTranslations),
              subtitle: const Text('B21, ČEP, ČSP, vlastní soubor'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LibraryScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.history_edu),
              title: const Text(S.studyPackTitle),
              subtitle: const Text('Původní text, slovník, souvislosti'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StudyPackScreen(),
                ),
              ),
            ),
            const _Header(S.backup),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                S.backupInfo,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text(S.exportBackup),
              subtitle: Text(switch (ref.watch(_lastBackupProvider)) {
                null => S.backupNever,
                final d => S.backupLast(d),
              }),
              onTap: () => _export(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text(S.importBackup),
              onTap: () => _import(context, ref),
            ),
            const _Header(S.about),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text(S.guide),
              subtitle: const Text(S.guideHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openGuide(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(S.aboutBody, style: theme.textTheme.bodyMedium),
            ),
            const _Header('Licence'),
            for (final t in ref.watch(translationsProvider))
              ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  child: Text(
                    t.abbreviation,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                title: Text(t.name),
                subtitle: Text(
                  [if (t.year != null) '${t.year}', ?t.license].join(' · '),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Písma Literata a Inter – SIL Open Font License. '
                '${S.studyPackCredits}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject() as RenderBox?;
    final data = {
      ...await ref.read(userDataRepositoryProvider).exportBackup(),
      // Verše nazpaměť a modlitby jsou v nastavení, ne v databázi – přidáme je zvlášť.
      'memoryVerses': ref.read(memoryProvider.notifier).exportList(),
      'prayers': ref.read(prayerProvider.notifier).exportList(),
      'preps': ref.read(prepProvider.notifier).exportList(),
      'settings': ref.read(appPreferencesProvider).exportSettings(),
    };
    final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final name = 'bible-zaloha-$date.json';
    // iPhone: nabídka sdílení → „Uložit do Souborů“; na webu bez podpory
    // sdílení souborů se soubor stáhne.
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(bytes),
            name: name,
            mimeType: 'application/json',
          ),
        ],
        fileNameOverrides: [name],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
    await ref.read(appPreferencesProvider).setLastBackup(DateTime.now());
    ref.invalidate(_lastBackupProvider);
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger.showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return;
    try {
      final json = jsonDecode(utf8.decode(await file.readAsBytes()));
      if (json is! Map<String, Object?>) {
        throw const InvalidBackupException('Kořen není objekt.');
      }
      final result = await ref
          .read(userDataRepositoryProvider)
          .importBackup(json);
      final memory = ref
          .read(memoryProvider.notifier)
          .importList(json['memoryVerses']);
      final prayers = ref
          .read(prayerProvider.notifier)
          .importList(json['prayers']);
      final preps = ref.read(prepProvider.notifier).importList(json['preps']);
      final settings = await ref
          .read(appPreferencesProvider)
          .importSettings(json['settings']);
      // Načíst znovu to, co se ze zálohy mohlo změnit.
      ref
        ..invalidate(readerSettingsProvider)
        ..invalidate(planProvider)
        ..invalidate(courseProgressProvider);
      say(S.backupImported(result.total + memory + prayers + preps + settings));
    } on InvalidBackupException {
      say(S.backupInvalid);
    } on FormatException {
      say(S.backupInvalid);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelLarge?.copyWith(
          letterSpacing: 2,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          SizedBox(
            width: 118,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(
              display,
              textAlign: TextAlign.end,
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// Výběr pozadí – malé živé náhledy.
class _AccentPicker extends ConsumerWidget {
  const _AccentPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(readerSettingsProvider.select((s) => s.accent));
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const labels = {
      AppAccent.gold: S.accentGold,
      AppAccent.olive: S.accentOlive,
      AppAccent.ocean: S.accentOcean,
      AppAccent.plum: S.accentPlum,
      AppAccent.terracotta: S.accentTerracotta,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          for (final accent in AppAccent.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: accent == selected,
                label: labels[accent],
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => ref
                      .read(readerSettingsProvider.notifier)
                      .setAccent(accent),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        _AccentSwatch(
                          tones: AccentTones.of(accent),
                          dark: dark,
                          selected: accent == selected,
                        ),
                        const SizedBox(height: 6),
                        ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[accent]!,
                              maxLines: 1,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: accent == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kruhový vzorek akcentu: přechod hlavní karty s tečkou akcentu.
class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.tones,
    required this.dark,
    required this.selected,
  });

  final AccentTones tones;
  final bool dark;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ring = dark ? tones.bright : tones.mid;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? ring : Colors.transparent,
          width: 2.5,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tones.heroEnd, tones.heroStart],
          ),
        ),
        child: Center(
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 22)
              : Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dark ? tones.bright : tones.mid,
                  ),
                ),
        ),
      ),
    );
  }
}

class _BackgroundPicker extends ConsumerWidget {
  const _BackgroundPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      readerSettingsProvider.select((s) => s.background),
    );
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    const labels = {
      AppBackgroundStyle.plain: S.backgroundPlain,
      AppBackgroundStyle.paper: S.backgroundPaper,
      AppBackgroundStyle.glow: S.backgroundGlow,
      AppBackgroundStyle.sky: S.backgroundSky,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          for (final style in AppBackgroundStyle.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  button: true,
                  selected: style == selected,
                  label: labels[style],
                  child: GestureDetector(
                    onTap: () => ref
                        .read(readerSettingsProvider.notifier)
                        .setBackground(style),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 74,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: style == selected
                                  ? palette.gold
                                  : palette.cardBorder,
                              width: style == selected ? 2 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: BackdropPainter(
                                style: style,
                                surface: theme.colorScheme.surface,
                                palette: palette,
                                dark: theme.brightness == Brightness.dark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[style]!,
                              maxLines: 1,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: style == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Výběr písma textu Bible s ukázkou „Aa“ v daném písmu.
class _FontPicker extends ConsumerWidget {
  const _FontPicker();

  static const _labels = {
    ReadingFont.literata: S.fontLiterata,
    ReadingFont.garamond: S.fontGaramond,
    ReadingFont.atkinson: S.fontAtkinson,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      readerSettingsProvider.select((s) => s.readingFont),
    );
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final f in ReadingFont.values) ...[
            if (f != ReadingFont.values.first) const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                selected: f == current,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => ref
                      .read(readerSettingsProvider.notifier)
                      .setReadingFont(f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: f == current
                          ? palette.gold.withValues(alpha: 0.12)
                          : palette.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: f == current ? palette.gold : palette.cardBorder,
                        width: f == current ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Aa',
                          style: TextStyle(
                            fontFamily: f.family,
                            fontSize: 26,
                            height: 1.2,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          _labels[f]!,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: f == current ? palette.gold : palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Velikost celé aplikace 50–150 %. Projeví se po puštění posuvníku
/// (jinak by se posuvník během tažení zvětšoval pod prstem).
class _UiScaleSlider extends ConsumerStatefulWidget {
  const _UiScaleSlider();

  @override
  ConsumerState<_UiScaleSlider> createState() => _UiScaleSliderState();
}

class _UiScaleSliderState extends ConsumerState<_UiScaleSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = ref.watch(uiScaleProvider);
    final value = _dragging ?? current;
    void apply(double v) {
      setState(() => _dragging = null);
      ref.read(uiScaleProvider.notifier).set(v);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
      child: Row(
        children: [
          Icon(Icons.zoom_out, color: theme.colorScheme.onSurfaceVariant),
          Expanded(
            child: Slider(
              value: value.clamp(UiScale.min, UiScale.max),
              min: UiScale.min,
              max: UiScale.max,
              divisions: ((UiScale.max - UiScale.min) * 10).round(),
              label: '${(value * 100).round()} %',
              onChanged: (v) => setState(() => _dragging = v),
              onChangeEnd: apply,
            ),
          ),
          Icon(Icons.zoom_in, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          SizedBox(
            width: 56,
            child: Text(
              '${(value * 100).round()} %',
              style: theme.textTheme.titleSmall,
            ),
          ),
          if (current != 1)
            IconButton(
              tooltip: S.uiScaleReset,
              icon: const Icon(Icons.restart_alt),
              onPressed: () => apply(1),
            ),
        ],
      ),
    );
  }
}
