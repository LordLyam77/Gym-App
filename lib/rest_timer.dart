import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'widgets.dart';

String fmtClock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

String fmtRest(int s) => s == 0
    ? 'Off'
    : (s % 60 == 0 ? '${s ~/ 60} min' : (s > 60 ? fmtClock(s) : '${s}s'));

/// One app-wide rest countdown, so it keeps running while you move between
/// the exercise page and the log sheet.
class RestTimer extends ChangeNotifier {
  int total = 0;
  int remaining = 0;
  bool finished = false;
  Timer? _tick;
  Timer? _clear;

  bool get active => remaining > 0 || finished;
  bool get running => remaining > 0;

  void start(int seconds) {
    if (seconds <= 0) return;
    _clear?.cancel();
    _tick?.cancel();
    total = seconds;
    remaining = seconds;
    finished = false;
    HapticFeedback.selectionClick();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _step());
    notifyListeners();
  }

  void _step() {
    remaining--;
    if (remaining <= 0) {
      remaining = 0;
      finished = true;
      _tick?.cancel();
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      _clear = Timer(const Duration(seconds: 6), stop);
    }
    notifyListeners();
  }

  /// Adjust the running countdown; never drops below 1 second.
  void add(int seconds) {
    if (!running) return;
    final next = (remaining + seconds).clamp(1, 3600);
    total = (total + next - remaining).clamp(next, 3600);
    remaining = next;
    notifyListeners();
  }

  void stop() {
    _tick?.cancel();
    _clear?.cancel();
    remaining = 0;
    total = 0;
    finished = false;
    notifyListeners();
  }
}

final restTimer = RestTimer();

/// Countdown card. Hidden when no rest is running.
class RestTimerBar extends StatelessWidget {
  final EdgeInsets margin;
  const RestTimerBar({super.key, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: restTimer,
      builder: (context, _) {
        final t = restTimer;
        if (!t.active) return const SizedBox.shrink();
        final done = t.finished;
        final f = t.total == 0 ? 1.0 : 1 - t.remaining / t.total;
        return Padding(
          padding: margin,
          child: Panel(
            color: AppColors.surface2,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 18,
                        color: done ? AppColors.accent : AppColors.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        done ? 'Rest over — next set' : 'Rest',
                        style: label(
                            color: done ? AppColors.accent : AppColors.secondary),
                      ),
                    ),
                    if (!done) Text(fmtClock(t.remaining), style: mono(28)),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: f.clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: AppColors.step,
                    color: done ? AppColors.accent : AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (!done) ...[
                      Expanded(
                        child: TextButton(
                          onPressed: () => t.add(-15),
                          child: Text('−15s', style: mono(13, color: AppColors.secondary)),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: () => t.add(15),
                          child: Text('+15s', style: mono(13, color: AppColors.secondary)),
                        ),
                      ),
                    ],
                    Expanded(
                      child: TextButton(
                        onPressed: t.stop,
                        child: Text(done ? 'Dismiss' : 'Skip'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
