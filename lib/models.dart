import 'dart:math';

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const weekdayShort = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

/// Formats a weight without useless trailing zeros: 60, 62.5, 61.25.
String fmtW(double w) {
  if (w == w.roundToDouble()) return w.toInt().toString();
  final s = w.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

class SetEntry {
  double weight;
  int reps;
  SetEntry(this.weight, this.reps);

  Map<String, dynamic> toJson() => {'w': weight, 'r': reps};
  factory SetEntry.fromJson(Map<String, dynamic> j) =>
      SetEntry((j['w'] as num).toDouble(), j['r'] as int);
}

class SessionLog {
  DateTime date;
  List<SetEntry> sets;
  SessionLog(this.date, this.sets);

  double get topWeight =>
      sets.isEmpty ? 0 : sets.map((s) => s.weight).reduce(max);

  int repsAt(double w) =>
      sets.where((s) => s.weight == w).fold(0, (a, s) => a + s.reps);

  double get volume => sets.fold(0.0, (a, s) => a + s.weight * s.reps);

  /// Epley estimated one-rep max of the best set.
  double get best1RM => sets.isEmpty
      ? 0
      : sets.map((s) => s.weight * (1 + s.reps / 30)).reduce(max);

  Map<String, dynamic> toJson() => {
        'd': date.toIso8601String(),
        's': sets.map((s) => s.toJson()).toList(),
      };
  factory SessionLog.fromJson(Map<String, dynamic> j) => SessionLog(
        DateTime.parse(j['d'] as String),
        (j['s'] as List)
            .map((s) => SetEntry.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

class Exercise {
  String id;
  String name;
  int sets;
  int repMin;
  int repMax;
  double increment;
  int restSeconds; // 0 = rest timer off
  List<SessionLog> history;

  Exercise({
    String? id,
    required this.name,
    this.sets = 3,
    this.repMin = 8,
    this.repMax = 12,
    this.increment = 2.5,
    this.restSeconds = 90,
    List<SessionLog>? history,
  })  : id = id ?? newId(),
        history = history ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sets': sets,
        'min': repMin,
        'max': repMax,
        'inc': increment,
        'rest': restSeconds,
        'h': history.map((h) => h.toJson()).toList(),
      };
  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        name: j['name'] as String,
        sets: j['sets'] as int,
        repMin: j['min'] as int,
        repMax: j['max'] as int,
        increment: (j['inc'] as num).toDouble(),
        restSeconds: (j['rest'] as int?) ?? 90,
        history: (j['h'] as List)
            .map((h) => SessionLog.fromJson(h as Map<String, dynamic>))
            .toList(),
      );
}

class DayPlan {
  String name;
  List<Exercise> exercises;
  DayPlan({this.name = '', List<Exercise>? exercises})
      : exercises = exercises ?? [];

  bool get isRest => exercises.isEmpty;
  String get title =>
      name.isNotEmpty ? name : (isRest ? 'Rest day' : 'Workout');

  Map<String, dynamic> toJson() => {
        'name': name,
        'ex': exercises.map((e) => e.toJson()).toList(),
      };
  factory DayPlan.fromJson(Map<String, dynamic> j) => DayPlan(
        name: j['name'] as String,
        exercises: (j['ex'] as List)
            .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

const monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// e.g. "Tue 15 Dec".
String fmtDay(DateTime d) =>
    '${weekdayNames[d.weekday - 1].substring(0, 3)} ${d.day} ${monthShort[d.month - 1]}';

/// Calendar date as yyyy-mm-dd, for per-day records.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
