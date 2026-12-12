import 'package:flutter_test/flutter_test.dart';
import 'package:overload/analysis.dart';
import 'package:overload/models.dart';
import 'package:overload/overload.dart';

SessionLog s(List<int> reps, double w) =>
    SessionLog(DateTime.now(), [for (final r in reps) SetEntry(w, r)]);

void main() {
  test('no history asks for a baseline', () {
    expect(recommend(Exercise(name: 'Bench')).type, RecType.start);
  });

  test('all sets at top of range -> overload', () {
    final e = Exercise(name: 'Bench', history: [s([12, 12, 12], 60)]);
    final r = recommend(e);
    expect(r.type, RecType.increase);
    expect(r.weight, 62.5);
    expect(r.targetReps, 8);
  });

  test('below range -> add reps', () {
    final e = Exercise(name: 'Bench', history: [s([9, 8, 8], 60)]);
    final r = recommend(e);
    expect(r.type, RecType.reps);
    expect(r.targetReps, 9);
  });

  test('three flat sessions -> deload', () {
    final e = Exercise(name: 'Bench', history: [
      s([10, 9, 8], 60),
      s([10, 9, 8], 60),
      s([9, 9, 8], 60),
    ]);
    final r = recommend(e);
    expect(r.type, RecType.deload);
    expect(r.weight, 55);
  });

  test('custom overload step is used', () {
    final e = Exercise(
        name: 'Curl', increment: 0.5, history: [s([12, 12, 12], 15)]);
    expect(recommend(e).weight, 15.5);
  });

  test('analysis computes strength gain, rate and PRs', () {
    final now = DateTime(2026, 12, 12);
    final e = Exercise(name: 'Squat', history: [
      SessionLog(now.subtract(const Duration(days: 14)), [SetEntry(100, 8)]),
      SessionLog(now.subtract(const Duration(days: 7)), [SetEntry(105, 8)]),
      SessionLog(now, [SetEntry(110, 8)]),
    ]);
    final st = ExerciseStats.of(e, 1);
    expect(st.prs, 2);
    expect(st.strengthPct.toStringAsFixed(1), '10.0');
    expect(st.kgPerWeek, 5);
    final o =
        Overview.of({1: DayPlan(name: 'Legs', exercises: [e])}, now: now);
    expect(o.totalSessions, 3);
    expect(o.insights, isNotEmpty);
  });

  SessionLog at(DateTime d, List<int> reps, double w) =>
      SessionLog(d, [for (final r in reps) SetEntry(w, r)]);

  test('failed jump holds the new weight with a date', () {
    final now = DateTime(2026, 12, 12);
    final e = Exercise(name: 'Bench', history: [
      at(now.subtract(const Duration(days: 4)), [12, 12, 12], 60),
      at(now, [7, 6, 5], 62.5), // below the 8 minimum
    ]);
    final r = recommend(e, now: now);
    expect(r.type, RecType.failed);
    expect(r.weight, 62.5);
    expect(r.targetReps, 8);
    expect(r.detail, contains('Tue 15 Dec'));
  });

  test('a big rep drop counts as a failed jump', () {
    final now = DateTime(2026, 12, 12);
    final e = Exercise(name: 'Bench', history: [
      at(now.subtract(const Duration(days: 4)), [12, 12, 12], 60),
      at(now, [9, 8, 8], 62.5), // 25 vs 36 reps, within range but -30%
    ]);
    expect(recommend(e, now: now).type, RecType.failed);
  });

  test('a normal jump is not a failure', () {
    final now = DateTime(2026, 12, 12);
    final e = Exercise(name: 'Bench', history: [
      at(now.subtract(const Duration(days: 4)), [12, 12, 12], 60),
      at(now, [10, 9, 9], 62.5),
    ]);
    expect(recommend(e, now: now).type, isNot(RecType.failed));
  });

  test('no new overload until the hold window passes', () {
    final fail = DateTime(2026, 12, 10);
    final e = Exercise(name: 'Bench', history: [
      at(fail.subtract(const Duration(days: 4)), [12, 12, 12], 60),
      at(fail, [7, 6, 5], 62.5),
      at(fail.add(const Duration(days: 1)), [12, 12, 12], 62.5),
    ]);
    expect(recommend(e, now: DateTime(2026, 12, 12)).type, RecType.hold);
    final later = recommend(e, now: DateTime(2026, 12, 14));
    expect(later.type, RecType.increase);
    expect(later.weight, 65);
  });
}
