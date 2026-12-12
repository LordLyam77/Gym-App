import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'theme.dart';

enum RecType { start, increase, almost, reps, hold, deload, failed }

/// Days to wait after a failed weight jump before suggesting another one.
const holdDays = 3;

/// A progressive-overload suggestion for the next session.
class Recommendation {
  final RecType type;
  final String title;
  final String detail;
  final double weight; // suggested working weight (0 = unknown)
  final int targetReps;

  const Recommendation(
      this.type, this.title, this.detail, this.weight, this.targetReps);

  bool get isOverload => type == RecType.increase;

  Color get color => switch (type) {
        RecType.increase => AppColors.accent,
        RecType.almost => AppColors.accent,
        RecType.deload => AppColors.red,
        RecType.hold => AppColors.amber,
        RecType.failed => AppColors.amber,
        RecType.start => AppColors.secondary,
        RecType.reps => AppColors.secondary,
      };

  IconData get icon => switch (type) {
        RecType.increase => Icons.trending_up_rounded,
        RecType.almost => Icons.local_fire_department_rounded,
        RecType.deload => Icons.south_rounded,
        RecType.hold => Icons.pause_circle_outline_rounded,
        RecType.failed => Icons.front_hand_rounded,
        RecType.start => Icons.flag_rounded,
        RecType.reps => Icons.add_circle_outline_rounded,
      };
}

double roundTo(double w, double step) =>
    step <= 0 ? w : (w / step).round() * step;

/// True when [cur] went up in weight from [prev] and the reps fell apart:
/// a set below the bottom of the range, or total reps down 25% or more.
bool failedJump(SessionLog prev, SessionLog cur, Exercise e) {
  final w = cur.topWeight;
  if (w <= prev.topWeight) return false;
  final top = cur.sets.where((s) => s.weight == w).toList();
  if (top.isEmpty) return false;
  final belowRange = top.any((s) => s.reps < e.repMin);
  final before = prev.repsAt(prev.topWeight);
  final after = cur.repsAt(w);
  final bigDrop = before > 0 && after <= before * 0.75;
  return belowRange || bigDrop;
}

/// The most recent session that was a failed jump, if any.
SessionLog? lastFailedJump(Exercise e) {
  final h = e.history;
  for (var i = h.length - 1; i > 0; i--) {
    if (failedJump(h[i - 1], h[i], e)) return h[i];
  }
  return null;
}

/// Double progression: work inside a rep range at a fixed weight. When every
/// set reaches the top of the range, add weight and restart at the bottom.
/// A failed jump holds the new weight for [holdDays] before the next jump.
/// Three sessions without progress triggers a ~10% deload.
Recommendation recommend(Exercise e, {DateTime? now}) {
  now ??= DateTime.now();
  final h = e.history;
  if (h.isEmpty) {
    return Recommendation(
      RecType.start,
      'Set your baseline',
      'Pick a weight you can lift for ${e.repMin}–${e.repMax} clean reps, then log it.',
      0,
      e.repMin,
    );
  }

  final last = h.last;
  final w = last.topWeight;
  final top = last.sets.where((s) => s.weight == w).toList();
  final hitAll = top.length >= e.sets && top.every((s) => s.reps >= e.repMax);

  final failed = lastFailedJump(e);
  final holdUntil = failed?.date.add(const Duration(days: holdDays));
  final holding = holdUntil != null && now.isBefore(holdUntil);

  // The jump just failed: keep that weight, rebuild the reps.
  if (h.length >= 2 && identical(failed, last)) {
    final best = top.map((s) => s.reps).reduce(max);
    return Recommendation(
      RecType.failed,
      'Hold the weight',
      'Reps dropped after the jump to ${fmtW(w)} kg (best set $best). '
          'Stay at ${fmtW(w)} kg and build back to ${e.repMin}+ reps. '
          '${holding ? 'New overload advice from ${fmtDay(holdUntil)}.' : 'Take it steady before the next jump.'}',
      w,
      e.repMin,
    );
  }

  if (hitAll && holding) {
    return Recommendation(
      RecType.hold,
      'Hold for a few days',
      'You maxed the range at ${fmtW(w)} kg, but your last jump was tough. '
          'Repeat ${fmtW(w)} kg; overload advice returns on ${fmtDay(holdUntil)}.',
      w,
      e.repMax,
    );
  }

  if (hitAll) {
    final nw = w + e.increment;
    return Recommendation(
      RecType.increase,
      'Time to overload',
      'You hit ${e.repMax} reps on every set at ${fmtW(w)} kg. '
          'Go ${fmtW(nw)} kg and aim for ${e.repMin}+ reps.',
      nw,
      e.repMin,
    );
  }

  // Count consecutive sessions with no improvement at the same weight.
  var stalls = 0;
  for (var i = h.length - 1; i > 0; i--) {
    final a = h[i], b = h[i - 1];
    if (a.topWeight == b.topWeight &&
        a.repsAt(a.topWeight) <= b.repsAt(b.topWeight)) {
      stalls++;
    } else {
      break;
    }
  }

  if (stalls >= 2) {
    final dw = roundTo(w * 0.9, e.increment);
    return Recommendation(
      RecType.deload,
      'Plateau — deload',
      'No progress for ${stalls + 1} sessions at ${fmtW(w)} kg. '
          'Drop to ${fmtW(dw)} kg, own the reps, then build back up.',
      dw,
      e.repMax,
    );
  }

  final minReps = top.isEmpty ? e.repMin : top.map((s) => s.reps).reduce(min);
  final target = (minReps + 1).clamp(e.repMin, e.repMax);

  if (stalls == 1) {
    return Recommendation(
      RecType.hold,
      'Push one more rep',
      'Same as last time at ${fmtW(w)} kg. Rest 2–3 min between sets '
          'and chase $target reps.',
      w,
      target,
    );
  }

  // How many reps short of the overload threshold?
  final counted = top.take(e.sets).fold<int>(0, (a, s) => a + min(s.reps, e.repMax));
  final missing = e.sets * e.repMax - counted;
  if (missing <= 2) {
    return Recommendation(
      RecType.almost,
      'Almost there',
      'Only $missing rep${missing == 1 ? '' : 's'} away from +${fmtW(e.increment)} kg. '
          'Stay at ${fmtW(w)} kg and hit ${e.repMax} on every set.',
      w,
      e.repMax,
    );
  }

  return Recommendation(
    RecType.reps,
    'Add reps',
    'Stay at ${fmtW(w)} kg — aim for $target+ reps per set. '
        'Hit ${e.sets}×${e.repMax} to unlock +${fmtW(e.increment)} kg.',
    w,
    target,
  );
}
