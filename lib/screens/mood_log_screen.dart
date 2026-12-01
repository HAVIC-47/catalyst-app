// Mood log — port of the web's /app/moods: every mood logged, day by day, newest
// first. The pen changes one (mood, what it was about, date, time, note), the bin
// deletes it; the calendar, dashboard and AI follow.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../util/format.dart';
import '../util/i18n.dart';
import '../util/limits.dart';
import '../widgets/mood_face.dart';
import '../widgets/ui.dart';
import 'entry_sheet.dart';

const _page = 30; // days shown before "Show more"

class MoodLogScreen extends StatefulWidget {
  const MoodLogScreen({super.key});

  @override
  State<MoodLogScreen> createState() => _MoodLogScreenState();
}

class _MoodLogScreenState extends State<MoodLogScreen> {
  int _shown = _page;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final app = context.watch<AppState>();

    // One group per day, newest day first; inside a day, earliest first.
    final byDay = <String, List<MoodLog>>{};
    for (final m in app.moods) {
      (byDay[m.loggedOn] ??= []).add(m);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final list in byDay.values) {
      list.sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    }

    return RefreshIndicator(
      onRefresh: app.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          PageHeader(
            kicker: trn(app.moods.length, 'Mood log · {n} entry', 'Mood log · {n} entries'),
            title: tr('Mood'),
            accent: tr('log.'),
            trailing: PrimaryButton(
              label: tr('Log mood'),
              icon: LucideIcons.plus,
              height: 42,
              onPressed: () => openEntry(context, tab: EntryTab.mood),
            ),
            below: Text(
              tr("Every mood you've logged. Tap the pencil to change one, or the bin to delete it."),
              style: bodyStyle(p, 13, color: p.muted(0.45), height: 1.4),
            ),
          ),
          if (!app.loading && app.moods.isEmpty)
            EmptyCard(tr("No moods logged yet. Tap Log mood, or a calendar day's Mood tab.")),
          for (final day in days.take(_shown)) _DayCard(day: day, list: byDay[day]!),
          if (days.length > _shown)
            Center(
              child: HairlineButton(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                onPressed: () => setState(() => _shown += _page),
                child: Text(tr('Show more'), style: bodyStyle(p, 14, color: p.muted(0.75))),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.list});

  final String day;
  final List<MoodLog> list;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final avg = list.fold<int>(0, (s, m) => s + m.mood) / list.length;
    final preset = moodPreset(avg.round());
    return CardBox(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
          child: Row(children: [
            Expanded(
              child: Text(fmt(fromDateKey(day), 'EEE · MMM d, yyyy').toUpperCase(), style: monoStyle(p, 11.5, color: p.muted(0.45), letterSpacing: 1.4)),
            ),
            if (list.length > 1) ...[
              MoodFace(preset.value, size: 14),
              const SizedBox(width: 6),
              Text(tr('Day average · {name}', {'name': preset.label}), style: bodyStyle(p, 11.5, color: p.tintText(preset.color))),
            ],
          ]),
        ),
        for (final (i, m) in list.indexed) _MoodRow(mood: m, first: i == 0),
      ]),
    );
  }
}

class _MoodRow extends StatelessWidget {
  const _MoodRow({required this.mood, required this.first});

  final MoodLog mood;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final m = mood;
    final preset = moodPreset(m.mood);
    final app = context.read<AppState>();
    return Container(
      decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: p.line))),
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: preset.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
          child: Center(child: MoodFace(m.mood, size: 20)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 2),
            // Wraps on a narrow phone (Bangla labels and times run longer).
            Wrap(spacing: 8, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(preset.label, style: bodyStyle(p, 14, weight: FontWeight.w500, color: p.tintText(preset.color))),
              Text(TimeOfDay.fromDateTime(parseTs(m.loggedAt)).format(context), style: monoStyle(p, 11, color: p.muted(0.4))),
            ]),
            if (m.tags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in m.tags)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: p.line)),
                    child: Text(tr('$t|tag'), style: bodyStyle(p, 11, color: p.muted(0.6))),
                  ),
              ]),
            ],
            if (m.note.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(m.note, style: bodyStyle(p, 13.5, color: p.muted(0.65), height: 1.45)),
            ],
          ]),
        ),
        IconButton(
          tooltip: tr('Edit'),
          visualDensity: VisualDensity.compact,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            barrierColor: Colors.black.withValues(alpha: 0.45),
            builder: (_) => _MoodEditSheet(mood: m),
          ),
          icon: Icon(LucideIcons.pencil, size: 16, color: p.muted(0.45)),
        ),
        TrashButton(onPressed: () async {
          if (!await confirm(context, tr('Delete this mood?'), action: tr('Delete'))) return;
          try {
            await app.removeMood(m.id);
          } catch (e) {
            if (context.mounted) showError(context, e);
          }
        }),
      ]),
    );
  }
}

class _MoodEditSheet extends StatefulWidget {
  const _MoodEditSheet({required this.mood});
  final MoodLog mood;

  @override
  State<_MoodEditSheet> createState() => _MoodEditSheetState();
}

class _MoodEditSheetState extends State<_MoodEditSheet> {
  late int _mood = widget.mood.mood;
  late final List<String> _tags = List.of(widget.mood.tags);
  late DateTime _date = fromDateKey(widget.mood.loggedOn);
  late TimeOfDay _time = TimeOfDay.fromDateTime(parseTs(widget.mood.loggedAt));
  late final _note = TextEditingController(text: widget.mood.note);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final day = toDateKey(_date);
    final hhmm = '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    try {
      await context.read<AppState>().editMood(
            widget.mood.id,
            mood: _mood,
            note: _note.text.trim(),
            tags: List.of(_tags),
            loggedOn: day,
            loggedAt: combineDateTime(day, hhmm),
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is PostgrestException ? e.message : e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final inset = MediaQuery.of(context).viewInsets.bottom;
    // Tags it already had that aren't in today's list stay pickable.
    final tagList = [...moodTags, ...widget.mood.tags.where((t) => !moodTags.contains(t))];

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: p.inkA(0.2), borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 14),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Label(fmt(fromDateKey(widget.mood.loggedOn), 'EEE · MMM d, yyyy')),
                    const SizedBox(height: 4),
                    Text(tr('Edit mood'), style: displayStyle(p, 28)),
                  ]),
                ),
                IconButton(tooltip: tr('Close'), onPressed: () => Navigator.pop(context), icon: Icon(LucideIcons.x, color: p.muted(0.4))),
              ]),
            ),
            Divider(color: p.line, height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    for (final m in moodPresets) ...[
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: _mood == m.value,
                          label: m.label,
                          child: GestureDetector(
                            onTap: () => setState(() => _mood = m.value),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              height: 74,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: _mood == m.value ? m.color.withValues(alpha: 0.1) : Colors.transparent,
                                border: Border.all(color: _mood == m.value ? m.color.withValues(alpha: 0.5) : p.line),
                              ),
                              child: ExcludeSemantics(
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  MoodFace(m.value, size: 26, muted: _mood != m.value, color: p.muted(0.4)),
                                  const SizedBox(height: 5),
                                  Text(
                                    m.label,
                                    style: bodyStyle(p, 10.5,
                                        weight: _mood == m.value ? FontWeight.w600 : FontWeight.w500,
                                        color: _mood == m.value ? p.tintText(m.color) : p.muted(0.4)),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (m.value != 5) const SizedBox(width: 6),
                    ],
                  ]),
                  const SizedBox(height: 22),
                  Label(tr('What was it about? · optional')),
                  const SizedBox(height: 9),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final t in tagList)
                      OptionChip(
                        label: tr('$t|tag'),
                        round: true,
                        selected: _tags.contains(t),
                        onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                      ),
                  ]),
                  const SizedBox(height: 22),
                  Row(children: [
                    Expanded(
                      child: FieldBlock(
                        label: tr('Date'),
                        child: DateButton(value: _date, hint: tr('Date'), onPicked: (d) => setState(() => _date = d ?? _date)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FieldBlock(
                        label: tr('Time'),
                        child: HairlineButton(
                          height: 46,
                          fill: p.inkA(0.02),
                          onPressed: () async {
                            final picked = await showTimePicker(context: context, initialTime: _time);
                            if (picked != null) setState(() => _time = picked);
                          },
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(_time.format(context), style: bodyStyle(p, 14, color: p.muted(0.8))),
                            const SizedBox(width: 10),
                            Icon(LucideIcons.clock, size: 16, color: p.muted(0.6)),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  FieldBlock(
                    label: tr('Note · optional'),
                    child: TextField(
                      controller: _note,
                      minLines: 3,
                      maxLines: 5,
                      inputFormatters: maxChars(Limits.note),
                      decoration: InputDecoration(hintText: tr('What shaped the mood right now?')),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: bodyStyle(p, 12, color: p.expense)),
                  ],
                ]),
              ),
            ),
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
              child: PrimaryButton(expand: true, busy: _busy, label: tr('Save changes'), onPressed: _busy ? null : _save),
            ),
          ]),
        ),
      ),
    );
  }
}
