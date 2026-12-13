import 'package:material_ui/material_ui.dart';

import 'analysis.dart';
import 'cardio.dart';
import 'models.dart';
import 'overload.dart';
import 'rest_timer.dart';
import 'store.dart';
import 'theme.dart';
import 'log_sheet.dart';
import 'widgets.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';

class ExerciseScreen extends StatelessWidget {
  final Exercise exercise;
  final int day;
  const ExerciseScreen({super.key, required this.exercise, required this.day});

  Future<void> _log(BuildContext context) async {
    final log = await showAppSheet<SessionLog>(
        context, LogSheet(exercise: exercise));
    if (log == null) return;
    final before = recommend(exercise);
    app.logSession(exercise, log);
    final after = recommend(exercise);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(after.isOverload && !before.isOverload
          ? 'Range maxed — next time: ${fmtW(after.weight)} kg'
          : 'Session saved'),
    ));
    await maybeCardioNudge(context, day);
  }

  Future<void> _edit(BuildContext context) async {
    final r = await showAppSheet<Exercise>(
        context, ExerciseForm(existing: exercise));
    if (r != null) app.updateExercise();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final e = exercise;
        final rec = recommend(e);
        final history = e.history.reversed.toList();
        final best = e.history.isEmpty
            ? null
            : e.history.map((h) => h.topWeight).reduce((a, b) => a > b ? a : b);
        final first = e.history.isEmpty ? null : e.history.first.topWeight;
        final gain = (best != null && first != null) ? best - first : 0.0;

        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.tune_rounded)),
              const SizedBox(width: 8),
            ],
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const RestTimerBar(margin: EdgeInsets.only(bottom: 8)),
                Row(children: [
                  if (e.restSeconds > 0) ...[
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(R.control)),
                        ),
                        onPressed: () => restTimer.start(e.restSeconds),
                        icon: const Icon(Icons.timer_outlined, size: 18),
                        label: Text(fmtClock(e.restSeconds),
                            style: mono(15, weight: FontWeight.w500)),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _log(context),
                      icon: const Icon(Icons.add_task_rounded),
                      label: const Text('Log session'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Text(weekdayNames[day - 1], style: label()),
              const SizedBox(height: 8),
              Text(e.name, style: display(36)),
              const SizedBox(height: 8),
              Text(
                  '${e.sets} sets · ${e.repMin}–${e.repMax} reps · +${fmtW(e.increment)} kg steps${e.restSeconds > 0 ? ' · ${fmtRest(e.restSeconds)} rest' : ''}',
                  style: body(size: 13, color: AppColors.secondary)),
              const SizedBox(height: 24),
              _RecHero(rec, e),
              const SizedBox(height: 8),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: IntrinsicHeight(
                  child: Row(children: [
                    _stat('Best', best == null ? '—' : '${fmtW(best)} kg'),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    _stat('Gained', gain <= 0 ? '—' : '+${fmtW(gain)} kg'),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    _stat('Sessions', '${e.history.length}'),
                  ]),
                ),
              ),
              if (e.history.length >= 2) ...[
                const SizedBox(height: 8),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Top weight', style: label()),
                      const SizedBox(height: 16),
                      ProgressChart(e.history
                          .skip(e.history.length > 16
                              ? e.history.length - 16
                              : 0)
                          .map((h) => h.topWeight)
                          .toList()),
                    ],
                  ),
                ),
              ],
              if (e.history.isNotEmpty) ...[
                const SizedBox(height: 8),
                _AnalysisCard(ExerciseStats.of(e, day)),
              ],
              const SizedBox(height: 32),
              Text('History', style: label()),
              const SizedBox(height: 8),
              if (history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No sessions yet — log your first one.',
                        style: body(size: 13, color: AppColors.muted)),
                  ),
                ),
              for (final h in history)
                Dismissible(
                  key: ObjectKey(h),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.red),
                  ),
                  onDismissed: (_) {
                    app.deleteLog(e, h);
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(
                        content: const Text('Session deleted'),
                        action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () => app.logSession(e, h)),
                      ));
                  },
                  child: _HistoryRow(h, e),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String t, String v) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t, style: label(size: 12, color: AppColors.muted)),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(v, style: mono(17)),
              ),
            ],
          ),
        ),
      );
}

class _AnalysisCard extends StatelessWidget {
  final ExerciseStats s;
  const _AnalysisCard(this.s);

  @override
  Widget build(BuildContext context) {
    final (statusText, statusColor) = s.status;
    Widget metric(String t, String v, {Color c = AppColors.text}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t, style: label(size: 12, color: AppColors.muted)),
              const SizedBox(height: 4),
              FittedBox(
                  fit: BoxFit.scaleDown, child: Text(v, style: mono(15, color: c))),
            ],
          ),
        );
    final pct = s.strengthPct;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Analysis', style: label()),
            const Spacer(),
            Dot(statusColor, size: 6),
            const SizedBox(width: 8),
            Text(statusText, style: label(size: 12, color: AppColors.secondary)),
          ]),
          const SizedBox(height: 12),
          Text(s.summary, style: body(size: 15, height: 1.45)),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          Row(children: [
            metric('Est. 1RM', '${fmtW(s.current1RM.roundToDouble())} kg'),
            metric(
              'Strength',
              s.hasTrend
                  ? '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%'
                  : '—',
              c: s.hasTrend && pct < 0 ? AppColors.red : AppColors.text,
            ),
            metric('Kg / week',
                s.hasTrend ? s.kgPerWeek.toStringAsFixed(1) : '—'),
            metric('PRs', '${s.prs}'),
          ]),
        ],
      ),
    );
  }
}

/// The moment of this screen: next session's prescription.
class _RecHero extends StatelessWidget {
  final Recommendation rec;
  final Exercise exercise;
  const _RecHero(this.rec, this.exercise);

  @override
  Widget build(BuildContext context) {
    final figure = rec.isOverload ? AppColors.accent : AppColors.text;
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Dot(rec.color),
            const SizedBox(width: 8),
            Text('Next session', style: label()),
          ]),
          const SizedBox(height: 16),
          Text(rec.title, style: display(20)),
          const SizedBox(height: 8),
          Text(rec.detail,
              style: body(size: 13, color: AppColors.secondary, height: 1.45)),
          if (rec.weight > 0) ...[
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(fmtW(rec.weight), style: display(48, color: figure)),
                const SizedBox(width: 8),
                Text('kg', style: mono(17, color: AppColors.muted, weight: FontWeight.w400)),
                const SizedBox(width: 16),
                Text('×  ${rec.targetReps}+ reps',
                    style: mono(17, weight: FontWeight.w400)),
              ],
            ),
          ],
          if (exercise.history.isNotEmpty) ...[
            const SizedBox(height: 20),
            RepLadder.of(exercise),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SessionLog log;
  final Exercise ex;
  const _HistoryRow(this.log, this.ex);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_date(log.date), style: label(color: AppColors.text)),
                const SizedBox(height: 4),
                Text('${fmtW(log.volume)} vol',
                    style: mono(12, color: AppColors.muted, weight: FontWeight.w400)),
              ],
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final s in log.sets)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(R.chip),
                    ),
                    child: Text(
                      '${fmtW(s.weight)} × ${s.reps}',
                      style: mono(12,
                          weight: FontWeight.w400,
                          color: s.reps >= ex.repMax
                              ? AppColors.accent
                              : AppColors.text),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
