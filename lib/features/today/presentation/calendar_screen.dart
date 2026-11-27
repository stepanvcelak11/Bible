import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../domain/entities/bible_entities.dart';
import '../../../domain/services/church_year.dart';
import '../../content/application/content_providers.dart';
import '../../content/presentation/church_year_screen.dart';
import '../../prep/application/prep_controller.dart';
import '../../prep/presentation/prep_screen.dart';
import '../../shell/home_shell.dart';
import '../application/today_providers.dart';

void openCalendar(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const CalendarScreen()));

/// Druh události v kalendáři (pořadí = důležitost v buňce dne).
enum _Kind { prep, preached, feast, plan, read }

class _Event {
  const _Event(this.kind, this.title, {this.subtitle = '', this.onTap});

  final _Kind kind;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

const _monthNames = [
  'Leden', 'Únor', 'Březen', 'Duben', 'Květen', 'Červen', //
  'Červenec', 'Srpen', 'Září', 'Říjen', 'Listopad', 'Prosinec',
];

const _weekdays = ['Po', 'Út', 'St', 'Čt', 'Pá', 'So', 'Ne'];

/// Kalendář: kdy a kde kážete, svátky církevního roku, plán čtení
/// a dny, kdy jste četli – v jednom měsíčním přehledu.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime _selected = _day(DateTime.now());

  /// Události měsíce po dnech.
  Map<DateTime, List<_Event>> _events(BuildContext context) {
    final out = <DateTime, List<_Event>>{};
    void add(DateTime d, _Event e) => (out[_day(d)] ??= []).add(e);
    final first = _month;
    final last = DateTime(_month.year, _month.month + 1, 0);
    bool inMonth(DateTime d) => !d.isBefore(first) && !_day(d).isAfter(last);

    // Přípravy: plánované datum a záznamy o kázání.
    for (final p in ref.watch(prepProvider)) {
      final title = p.title.isEmpty ? S.prepUntitled : p.title;
      if (p.date case final d? when inMonth(d)) {
        add(
          d,
          _Event(
            _Kind.prep,
            title,
            subtitle: [
              p.kind.label,
              for (final x in p.passages) passageLabel(ref, x),
            ].join(' · '),
            onTap: () => openPrep(context, p.id),
          ),
        );
      }
      for (final done in p.preached) {
        if (!inMonth(done.date)) continue;
        add(
          done.date,
          _Event(
            _Kind.preached,
            title,
            subtitle: done.place.isEmpty
                ? S.prepPreachedShort
                : '${S.prepPreachedShort} · ${done.place}',
            onTap: () => openPrep(context, p.id),
          ),
        );
      }
    }

    // Svátky církevního roku (oba roky, které měsíc protíná).
    final feasts = ref.watch(churchYearProvider).value?.$2 ?? const {};
    for (final y in {ChurchYear.of(first), ChurchYear.of(last)}) {
      for (final MapEntry(key: id, value: d) in y.feasts.entries) {
        final item = feasts[id];
        if (item == null || !inMonth(d)) continue;
        add(
          d,
          _Event(
            _Kind.feast,
            item.name,
            subtitle: [
              for (final x in item.passages.take(2)) passageLabel(ref, x),
            ].join(' · '),
            onTap: () => openChurchYear(context),
          ),
        );
      }
    }

    // Plán čtení: den plánu podle data začátku.
    final plan = ref.watch(planProvider).value;
    if (plan != null) {
      for (var i = 0; i < plan.schedule.length; i++) {
        final d = _day(plan.start).add(Duration(days: i));
        if (!inMonth(d)) continue;
        final refs = plan.schedule[i];
        if (refs.isEmpty) continue;
        final book = ref.read(bookByIdProvider(refs.first.bookId)).name;
        final chapters = {for (final r in refs) r.chapter}.toList()..sort();
        add(
          d,
          _Event(
            _Kind.plan,
            '${plan.plan.name}: $book ${chapters.first}'
            '${chapters.length > 1 ? '–${chapters.last}' : ''}',
            subtitle: plan.done.contains(i) ? S.calendarPlanDone : '',
            onTap: () => openReaderAt(
              context,
              ref,
              VerseRef(refs.first.bookId, refs.first.chapter, 1),
            ),
          ),
        );
      }
    }

    // Kdy jste četli.
    final read = ref.watch(dailyReadingProvider).value ?? const {};
    for (final MapEntry(key: d, value: n) in read.entries) {
      if (inMonth(d) && n > 0) {
        add(d, _Event(_Kind.read, S.calendarRead(n)));
      }
    }
    for (final l in out.values) {
      l.sort((a, b) => a.kind.index.compareTo(b.kind.index));
    }
    return out;
  }

  Color _color(_Kind k, AppPalette palette) => switch (k) {
    _Kind.prep => palette.gold,
    _Kind.preached => const Color(0xFF3E8E5E),
    _Kind.feast => const Color(0xFF7A55A8),
    _Kind.plan => const Color(0xFF3F7CAC),
    _Kind.read => palette.muted,
  };

  IconData _icon(_Kind k) => switch (k) {
    _Kind.prep => Icons.edit_note,
    _Kind.preached => Icons.check_circle_outline,
    _Kind.feast => Icons.church_outlined,
    _Kind.plan => Icons.event_note_outlined,
    _Kind.read => Icons.menu_book_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final events = _events(context);
    final today = _day(DateTime.now());
    final first = _month;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1; // Pondělí první.
    final cells = lead + days;
    final selectedEvents = events[_selected] ?? const <_Event>[];
    final season = ChurchYear.of(_selected).seasonOf(_selected);

    return ReadableWidth(
      child: Scaffold(
        appBar: AppBar(
          title: const Text(S.calendar),
          actions: [
            TextButton(
              onPressed: () => setState(() {
                _month = DateTime(today.year, today.month);
                _selected = today;
              }),
              child: const Text(S.calendarToday),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: S.calendarPrev,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${_monthNames[_month.month - 1]} ${_month.year}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: S.calendarNext,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                for (final w in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var row = 0; row * 7 < cells; row++)
              Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: switch (row * 7 + col - lead + 1) {
                        final n when n < 1 || n > days => const SizedBox(
                          height: 58,
                        ),
                        final n => _DayCell(
                          day: n,
                          today:
                              DateTime(_month.year, _month.month, n) == today,
                          selected:
                              DateTime(_month.year, _month.month, n) ==
                              _selected,
                          sunday: col == 6,
                          dots: [
                            for (final e
                                in events[DateTime(
                                      _month.year,
                                      _month.month,
                                      n,
                                    )] ??
                                    const <_Event>[])
                              _color(e.kind, palette),
                          ],
                          onTap: () => setState(
                            () => _selected = DateTime(
                              _month.year,
                              _month.month,
                              n,
                            ),
                          ),
                        ),
                      },
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final (k, label) in const [
                  (_Kind.prep, S.calendarLegendPrep),
                  (_Kind.preached, S.calendarLegendPreached),
                  (_Kind.feast, S.calendarLegendFeast),
                  (_Kind.plan, S.calendarLegendPlan),
                  (_Kind.read, S.calendarLegendRead),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _color(k, palette),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(label, style: theme.textTheme.labelSmall),
                    ],
                  ),
              ],
            ),
            const Divider(height: 28),
            Text(
              '${_weekdayName(_selected)} ${_selected.day}. ${_selected.month}. '
              '· ${S.calendarSeason(season)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (selectedEvents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  S.calendarEmptyDay,
                  style: TextStyle(color: palette.muted),
                ),
              ),
            for (final e in selectedEvents)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(_icon(e.kind), color: _color(e.kind, palette)),
                  title: Text(e.title),
                  subtitle: e.subtitle.isEmpty ? null : Text(e.subtitle),
                  trailing: e.onTap == null
                      ? null
                      : const Icon(Icons.chevron_right),
                  onTap: e.onTap,
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _planPrep(context),
                icon: const Icon(Icons.add),
                label: Text(S.calendarPlanPrep(_selected.day, _selected.month)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Nová příprava s datem vybraného dne.
  void _planPrep(BuildContext context) {
    final controller = ref.read(prepProvider.notifier);
    final p = controller.create();
    controller.update(p.copyWith(date: () => _selected));
    openPrep(context, p.id);
  }
}

String _weekdayName(DateTime d) => const [
  'Pondělí', 'Úterý', 'Středa', 'Čtvrtek', 'Pátek', 'Sobota', 'Neděle', //
][d.weekday - 1];

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.today,
    required this.selected,
    required this.sunday,
    required this.dots,
    required this.onTap,
  });

  final int day;
  final bool today;
  final bool selected;
  final bool sunday;
  final List<Color> dots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    // Každá barva jednou (víc událostí stejného druhu = jedna tečka).
    final unique = {...dots}.take(4).toList();
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: selected
            ? palette.gold.withValues(alpha: 0.2)
            : (dots.isEmpty ? Colors.transparent : palette.card),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: today ? palette.gold : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: today ? FontWeight.w800 : FontWeight.w500,
                    color: sunday ? const Color(0xFFC0503A) : null,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final c in unique)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
