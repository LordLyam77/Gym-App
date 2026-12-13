import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:material_ui/material_ui.dart' show Color;

import 'models.dart';
import 'theme.dart';

/// Holds the weekly split and persists it locally on every change.
class AppState extends ChangeNotifier {
  static const _key = 'overload_v1';

  final Map<int, DayPlan> days = {for (var d = 1; d <= 7; d++) d: DayPlan()};
  SharedPreferences? _prefs;
  static const _accentKey = 'accent_v1';

  /// Saves the accent and repaints every screen with it.
  void setAccent(Color c) {
    AppColors.accent = c;
    _prefs?.setInt(_accentKey, c.toARGB32());
    notifyListeners();
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final a = _prefs!.getInt(_accentKey);
    if (a != null) AppColors.accent = Color(a);
    _loadCardio();
    final raw = _prefs!.getString(_key);
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map.forEach((k, v) {
        days[int.parse(k)] = DayPlan.fromJson(v as Map<String, dynamic>);
      });
    } catch (e) {
      debugPrint('Could not read saved data: $e');
    }
  }

  // ───── Cardio (web app only) ─────

  static const _cardioKey = 'cardio_v1';

  /// Weekdays (1 = Monday) planned for cardio.
  final Set<int> cardioDays = {};

  /// Dates (yyyy-mm-dd) when cardio was done.
  final Set<String> cardioDone = {};

  /// When the cardio days were last changed. Days before this never count
  /// as missed, so picking a day doesn't instantly flag last week.
  DateTime? cardioSince;

  /// Date of the last motivation sheet, so it shows at most once a day.
  String? cardioNudged;

  void _loadCardio() {
    final raw = _prefs!.getString(_cardioKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      cardioDays.addAll((j['days'] as List? ?? const []).cast<int>());
      cardioDone.addAll((j['done'] as List? ?? const []).cast<String>());
      final s = j['since'] as String?;
      cardioSince = s == null ? null : DateTime.tryParse(s);
      cardioNudged = j['nudged'] as String?;
    } catch (e) {
      debugPrint('Could not read cardio data: $e');
    }
  }

  void _saveCardio() {
    _prefs?.setString(
        _cardioKey,
        jsonEncode({
          'days': cardioDays.toList()..sort(),
          'done': cardioDone.toList()..sort(),
          'since': cardioSince?.toIso8601String(),
          'nudged': cardioNudged,
        }));
    notifyListeners();
  }

  void toggleCardioDay(int weekday) {
    if (!cardioDays.remove(weekday)) cardioDays.add(weekday);
    cardioSince = DateTime.now();
    _saveCardio();
  }

  void setCardioDone(DateTime date, bool done) {
    final k = dayKey(date);
    done ? cardioDone.add(k) : cardioDone.remove(k);
    _saveCardio();
  }

  void markCardioNudged(DateTime date) {
    cardioNudged = dayKey(date);
    _saveCardio();
  }

  void _commit() {
    final data = days.map((k, v) => MapEntry('$k', v.toJson()));
    _prefs?.setString(_key, jsonEncode(data));
    notifyListeners();
  }

  void renameDay(int day, String name) {
    days[day]!.name = name.trim();
    _commit();
  }

  void addExercise(int day, Exercise e) {
    days[day]!.exercises.add(e);
    _commit();
  }

  void insertExercise(int day, int index, Exercise e) {
    days[day]!.exercises.insert(index, e);
    _commit();
  }

  void updateExercise() => _commit();

  void deleteExercise(int day, Exercise e) {
    days[day]!.exercises.remove(e);
    _commit();
  }

  void reorder(int day, int oldIndex, int newIndex) {
    final list = days[day]!.exercises;
    list.insert(newIndex, list.removeAt(oldIndex));
    _commit();
  }

  void logSession(Exercise e, SessionLog log) {
    e.history
      ..add(log)
      ..sort((a, b) => a.date.compareTo(b.date));
    _commit();
  }

  void deleteLog(Exercise e, SessionLog log) {
    e.history.remove(log);
    _commit();
  }

  /// Copies another day's exercises (fresh history) into [day].
  void copyDay(int from, int to) {
    final src = days[from]!;
    days[to] = DayPlan(
      name: src.name,
      exercises: src.exercises
          .map((e) => Exercise(
                name: e.name,
                sets: e.sets,
                repMin: e.repMin,
                repMax: e.repMax,
                increment: e.increment,
                restSeconds: e.restSeconds,
              ))
          .toList(),
    );
    _commit();
  }
}

final app = AppState();
