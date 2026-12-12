import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'overload.dart';
import 'theme.dart';

DateTime weekStart(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

/// Progress numbers for one exercise.
class ExerciseStats {
  final Exercise exercise;
  final int day;
  final Recommendation rec;
  final int sessions;
  final double startWeight;
  final double currentWeight;
  final double start1RM;
  final double current1RM;
  final double best1RM;
  final int prs; // sessions that beat every earlier estimated 1RM
  final double weeks; // time between first and last session
  final DateTime? firstDate;

  ExerciseStats._(
    this.exercise,
    this.day,
    this.rec,
    this.sessions,
    this.startWeight,
    this.currentWeight,
    this.start1RM,
    this.current1RM,
    this.best1RM,
    this.prs,
    this.weeks,
    this.firstDate,
  );

  factory ExerciseStats.of(Exercise e, int day) {
    final h = e.history;
    if (h.isEmpty) {
      return ExerciseStats._(e, day, recommend(e), 0, 0, 0, 0, 0, 0, 0, 0, null);
    }
    var best = 0.0;
    var prs = 0;
    for (var i = 0; i < h.length; i++) {
      final v = h[i].best1RM;
      if (i > 0 && v > best) prs++;
      best = max(best, v);
    }
    final days = h.last.date.difference(h.first.date).inHours / 24;
    return ExerciseStats._(
      e,
      day,
      recommend(e),
      h.length,
      h.first.topWeight,
      h.last.topWeight,
      h.first.best1RM,
      h.last.best1RM,
      best,
      prs,
      days / 7,
      h.first.date,
    );
  }

  bool get hasTrend => sessions >= 2;
  double get weightGain => currentWeight - startWeight;
  double get strengthPct =>
      start1RM == 0 ? 0 : (current1RM - start1RM) / start1RM * 100;
  double get kgPerWeek => weeks < 0.5 ? weightGain : weightGain / weeks;

  /// Short label + colour describing where the lift is right now.
  (String, Color) get status => switch (rec.type) {
        RecType.start => ('No data', AppColors.step),
        RecType.increase => ('Ready to overload', AppColors.accent),
        RecType.almost => ('Close to overload', AppColors.accent),
        RecType.reps => ('Progressing', AppColors.secondary),
        RecType.hold => ('Slowing down', AppColors.amber),
        RecType.failed => ('Holding after jump', AppColors.amber),
        RecType.deload => ('Plateau', AppColors.red),
      };

  /// One plain-language sentence summarising this lift.
  String get summary {
    if (sessions == 0) return 'Log a session to start tracking this lift.';
    if (!hasTrend) {
      return 'First session logged at ${fmtW(currentWeight)} kg. '
          'Log one more to see a trend.';
    }
    final pct = strengthPct;
    final span = weeks < 1
        ? '$sessions sessions'
        : '${weeks.round()} week${weeks.round() == 1 ? '' : 's'}';
    final dir = pct > 0.5
        ? 'up ${pct.toStringAsFixed(1)}%'
        : pct < -0.5
            ? 'down ${pct.abs().toStringAsFixed(1)}%'
            : 'flat';
    var s = 'Estimated strength is $dir over $span '
        '(${fmtW(start1RM.roundToDouble())} → ${fmtW(current1RM.roundToDouble())} kg 1RM).';
    if (weightGain > 0 && weeks >= 1) {
      s += ' Working weight climbs ~${kgPerWeek.toStringAsFixed(1)} kg/week.';
    }
    return s;
  }
}

class Insight {
  final IconData icon;
  final Color color;
  final String text;
  const Insight(this.icon, this.color, this.text);
}

/// Progress across the whole split.
class Overview {
  final List<ExerciseStats> stats; // sorted: most improved first
  final List<(DateTime, double)> weeklyVolume; // oldest → newest, 8 weeks
  final int totalSessions;
  final int prsLast30;
  final int activeWeeksOf4;
  final List<Insight> insights;

  Overview._(this.stats, this.weeklyVolume, this.totalSessions,
      this.prsLast30, this.activeWeeksOf4, this.insights);

  double get thisWeek => weeklyVolume.last.$2;
  double get lastWeek => weeklyVolume[weeklyVolume.length - 2].$2;
  double get prevWeek => weeklyVolume[weeklyVolume.length - 3].$2;

  /// Last full week vs the week before (the current week is unfinished).
  double? get volumeChangePct =>
      prevWeek == 0 ? null : (lastWeek - prevWeek) / prevWeek * 100;

  double? get avgStrengthPct {
    final t = stats.where((s) => s.hasTrend).toList();
    if (t.isEmpty) return null;
    return t.fold(0.0, (a, s) => a + s.strengthPct) / t.length;
  }

  factory Overview.of(Map<int, DayPlan> days, {DateTime? now}) {
    now ??= DateTime.now();
    final stats = <ExerciseStats>[
      for (final en in days.entries)
        for (final e in en.value.exercises) ExerciseStats.of(e, en.key),
    ]..sort((a, b) {
        if (a.hasTrend != b.hasTrend) return a.hasTrend ? -1 : 1;
        return b.strengthPct.compareTo(a.strengthPct);
      });

    final logs = [
      for (final s in stats) ...s.exercise.history,
    ];

    // Weekly volume, last 8 weeks.
    final thisWeek = weekStart(now);
    final weeks = [
      for (var i = 7; i >= 0; i--) thisWeek.subtract(Duration(days: 7 * i))
    ];
    final vol = {for (final w in weeks) w: 0.0};
    final active = <DateTime>{};
    var prs30 = 0;
    for (final l in logs) {
      final w = weekStart(l.date);
      if (vol.containsKey(w)) vol[w] = vol[w]! + l.volume;
      active.add(w);
    }
    final cutoff = now.subtract(const Duration(days: 30));
    for (final s in stats) {
      var best = 0.0;
      final h = s.exercise.history;
      for (var i = 0; i < h.length; i++) {
        if (i > 0 && h[i].best1RM > best && h[i].date.isAfter(cutoff)) prs30++;
        best = max(best, h[i].best1RM);
      }
    }
    final activeOf4 = weeks.skip(4).where(active.contains).length;

    final ov = Overview._(
      stats,
      [for (final w in weeks) (w, vol[w]!)],
      logs.length,
      prs30,
      activeOf4,
      [],
    );
    ov.insights.addAll(_insights(ov));
    return ov;
  }

  static List<Insight> _insights(Overview o) {
    final out = <Insight>[];
    final trending = o.stats.where((s) => s.hasTrend).toList();

    if (trending.isNotEmpty && trending.first.strengthPct > 0.5) {
      final b = trending.first;
      out.add(Insight(Icons.emoji_events_rounded, AppColors.accent,
          'Most improved: ${b.exercise.name}, +${b.strengthPct.toStringAsFixed(1)}% estimated strength.'));
    }

    final ready = o.stats.where((s) => s.rec.isOverload).toList();
    if (ready.isNotEmpty) {
      out.add(Insight(Icons.trending_up_rounded, AppColors.accent,
          '${ready.length} lift${ready.length == 1 ? ' is' : 's are'} ready for more weight: ${ready.map((s) => s.exercise.name).join(', ')}.'));
    }

    for (final s in o.stats.where((s) => s.rec.type == RecType.failed)) {
      out.add(Insight(Icons.front_hand_rounded, AppColors.amber,
          '${s.exercise.name}: the jump to ${fmtW(s.rec.weight)} kg was tough. Holding that weight while the reps come back.'));
    }

    final stuck = o.stats.where((s) => s.rec.type == RecType.deload).toList();
    for (final s in stuck) {
      out.add(Insight(Icons.south_rounded, AppColors.red,
          '${s.exercise.name} has stalled for 3 sessions. A deload to ${fmtW(s.rec.weight)} kg should help you break through.'));
    }

    final down = trending.where((s) => s.strengthPct < -2).toList();
    for (final s in down) {
      out.add(Insight(Icons.warning_amber_rounded, AppColors.amber,
          '${s.exercise.name} is ${s.strengthPct.abs().toStringAsFixed(0)}% below where it started. Check sleep, food and recovery.'));
    }

    final vc = o.volumeChangePct;
    if (vc != null && vc.abs() >= 5) {
      out.add(Insight(
          vc > 0 ? Icons.stacked_bar_chart_rounded : Icons.trending_down_rounded,
          vc > 0 ? AppColors.secondary : AppColors.amber,
          'Last week\'s volume was ${vc > 0 ? 'up' : 'down'} ${vc.abs().toStringAsFixed(0)}% on the week before.'));
    }

    if (o.totalSessions > 0) {
      out.add(Insight(
          Icons.calendar_month_rounded,
          o.activeWeeksOf4 >= 3 ? AppColors.accent : AppColors.amber,
          o.activeWeeksOf4 >= 3
              ? 'Consistent: you trained in ${o.activeWeeksOf4} of the last 4 weeks. Keep it up.'
              : 'You trained in ${o.activeWeeksOf4} of the last 4 weeks. Consistency drives overload.'));
    }

    final noData = o.stats.where((s) => s.sessions == 0).length;
    if (noData > 0) {
      out.add(Insight(Icons.hourglass_empty_rounded, AppColors.muted,
          '$noData exercise${noData == 1 ? ' has' : 's have'} no sessions logged yet.'));
    }
    return out;
  }
}
