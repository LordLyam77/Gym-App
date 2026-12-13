import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Cardio days live in the iPhone web app only. The Android build skips them.
const cardioEnabled = kIsWeb;

DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

/// The most recent planned cardio day in the last week (not today) that
/// wasn't ticked off. Days before [since] never count.
DateTime? missedCardioDay({
  required Set<int> cardioDays,
  required Set<String> done,
  required DateTime now,
  DateTime? since,
}) {
  if (cardioDays.isEmpty) return null;
  final today = _date(now);
  final start = since == null ? null : _date(since);
  for (var back = 1; back <= 7; back++) {
    final d = today.subtract(Duration(days: back));
    if (start != null && d.isBefore(start)) break;
    if (cardioDays.contains(d.weekday) && !done.contains(dayKey(d))) return d;
  }
  return null;
}

/// True once every exercise in [plan] has a session logged on [now]'s date.
bool finishedForDay(DayPlan plan, DateTime now) {
  if (plan.exercises.isEmpty) return false;
  final today = _date(now);
  return plan.exercises.every((e) => e.history.any((h) => _date(h.date) == today));
}

/// Why cardio is worth it. Each reminder leads with one of the first four
/// (the look-good ones), plus two others at random.
const cardioReasons = <(IconData, String, String)>[
  (Icons.local_fire_department_rounded, 'Lose the belly fat',
      'Cardio burns the layer that hides the work you put in here.'),
  (Icons.accessibility_new_rounded, 'Look good with your shirt off',
      'Muscle shows when the fat on top of it comes down.'),
  (Icons.grid_view_rounded, 'See your abs',
      'Everyone has them. Lower body fat is what makes them visible.'),
  (Icons.wb_sunny_rounded, 'Beach-ready all year',
      'Stay lean between bulks instead of starting over every summer.'),
  (Icons.favorite_rounded, 'A stronger heart',
      'Better conditioning means faster recovery between heavy sets.'),
  (Icons.bolt_rounded, 'More stamina',
      'Last reps and long sessions feel easier when your engine is fit.'),
  (Icons.bedtime_rounded, 'Sleep better, feel better',
      'Regular cardio improves sleep, mood and energy for the next session.'),
];

/// After the last exercise of the day: nudges when a cardio day was missed
/// (or today's cardio is still open). Shows at most once a day.
Future<void> maybeCardioNudge(BuildContext context, int weekday) async {
  if (!cardioEnabled) return;
  final now = DateTime.now();
  if (weekday != now.weekday) return;
  if (!finishedForDay(app.days[weekday]!, now)) return;
  if (app.cardioNudged == dayKey(now)) return;

  final missed = missedCardioDay(
    cardioDays: app.cardioDays,
    done: app.cardioDone,
    now: now,
    since: app.cardioSince,
  );
  final todayOpen = app.cardioDays.contains(now.weekday) &&
      !app.cardioDone.contains(dayKey(now));
  if (missed == null && !todayOpen) return;

  app.markCardioNudged(now);
  if (!context.mounted) return;
  HapticFeedback.mediumImpact();
  await showAppSheet<void>(
      context, CardioNudgeSheet(missed: missed, todayOpen: todayOpen));
}

class CardioNudgeSheet extends StatelessWidget {
  final DateTime? missed;
  final bool todayOpen;
  const CardioNudgeSheet({super.key, this.missed, required this.todayOpen});

  @override
  Widget build(BuildContext context) {
    // Lead with a look-good reason (the first four), then two others.
    final rnd = Random();
    final looks = cardioReasons.take(4).toList()..shuffle(rnd);
    final rest = [...looks.skip(1), ...cardioReasons.skip(4)]..shuffle(rnd);
    final reasons = [looks.first, ...rest];
    final m = missed;
    final title = m != null
        ? 'You skipped cardio on ${weekdayNames[m.weekday - 1]}'
        : 'Lifting done. Cardio\'s next';
    final sub = m != null
        ? 'Strong work today. Make it up today or tomorrow, and remember why:'
        : 'Today is a cardio day. 20 minutes is enough. Remember why:';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.directions_run_rounded,
                color: AppColors.accent, size: 28),
          ),
          const SizedBox(height: 16),
          Text(title, style: display(24)),
          const SizedBox(height: 8),
          Text(sub,
              style: body(size: 14, color: AppColors.secondary, height: 1.4)),
          const SizedBox(height: 20),
          for (final (icon, head, line) in reasons.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                color: AppColors.surface2,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 20, color: AppColors.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(head,
                              style: label(color: AppColors.text, size: 15)),
                          const SizedBox(height: 4),
                          Text(line,
                              style: body(
                                  size: 13,
                                  color: AppColors.secondary,
                                  height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(m != null ? 'I\'ll make it up' : 'On it'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              app.setCardioDone(m ?? DateTime.now(), true);
              Navigator.pop(context);
            },
            child: Text(m != null
                ? 'I did it on ${weekdayNames[m.weekday - 1]}, mark it done'
                : 'Already done, mark it'),
          ),
        ],
      ),
    );
  }
}

/// Home screen card for a cardio day. Only today's can be ticked off.
class CardioCard extends StatelessWidget {
  final int weekday;
  const CardioCard({super.key, required this.weekday});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = weekday == now.weekday;
    final done = isToday && app.cardioDone.contains(dayKey(now));
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(children: [
          Icon(Icons.directions_run_rounded,
              size: 20, color: done ? AppColors.accent : AppColors.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cardio', style: label(color: AppColors.text, size: 15)),
                const SizedBox(height: 2),
                Text(
                  !isToday
                      ? 'Planned for this day'
                      : done
                          ? 'Done today. Nice'
                          : '20–30 min: run, bike, row or incline walk',
                  style: body(size: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (isToday)
            IconButton(
              tooltip: done ? 'Mark not done' : 'Mark cardio done',
              onPressed: () {
                HapticFeedback.selectionClick();
                app.setCardioDone(now, !done);
              },
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: done ? AppColors.accent : AppColors.muted,
              ),
            ),
        ]),
      ),
    );
  }
}

/// Settings section: pick cardio weekdays.
class CardioDaysPicker extends StatelessWidget {
  const CardioDaysPicker({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cardio days', style: label(color: AppColors.text, size: 15)),
            const SizedBox(height: 4),
            Text(
              'Tick cardio off on the home screen. Miss a day and you\'ll get a reminder after your last exercise.',
              style: body(size: 13, color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var d = 1; d <= 7; d++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _DayToggle(
                        letter: weekdayShort[d - 1][0],
                        on: app.cardioDays.contains(d),
                        name: weekdayNames[d - 1],
                        onTap: () {
                          HapticFeedback.selectionClick();
                          app.toggleCardioDay(d);
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
}

class _DayToggle extends StatelessWidget {
  final String letter;
  final String name;
  final bool on;
  final VoidCallback onTap;
  const _DayToggle(
      {required this.letter,
      required this.name,
      required this.on,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        toggled: on,
        label: 'Cardio on $name',
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: ease,
            height: 56,
            decoration: BoxDecoration(
              color: on ? AppColors.accent : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? AppColors.accent : AppColors.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(letter,
                    style: display(15,
                        color: on ? AppColors.onAccent : AppColors.text)),
                const SizedBox(height: 4),
                Icon(Icons.directions_run_rounded,
                    size: 14,
                    color: on
                        ? AppColors.onAccent
                        : AppColors.step),
              ],
            ),
          ),
        ),
      );
}
