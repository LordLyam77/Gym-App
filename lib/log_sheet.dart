import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'overload.dart';
import 'rest_timer.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Set-by-set logging: enter one set, tap "Log set", rest, repeat, then
/// "Finish exercise". Returns the session, or null if nothing was logged.
class LogSheet extends StatefulWidget {
  final Exercise exercise;
  const LogSheet({super.key, required this.exercise});

  @override
  State<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<LogSheet> {
  Exercise get e => widget.exercise;
  late final Recommendation rec = recommend(e);
  final logged = <SetEntry>[];
  bool _finished = false;

  late final _weight =
      TextEditingController(text: rec.weight > 0 ? fmtW(rec.weight) : '');
  late final _reps = TextEditingController(text: '${rec.targetReps}');

  double get _step => e.increment > 0 ? e.increment : 2.5;
  bool get _targetDone => logged.length >= e.sets;
  int get _next => logged.length + 1;

  double? get _w => double.tryParse(_weight.text.replaceAll(',', '.'));
  int? get _r => int.tryParse(_reps.text);
  bool get _valid => (_w ?? -1) >= 0 && (_r ?? 0) > 0;

  @override
  void dispose() {
    // Closed the sheet without finishing: keep the sets that were logged.
    if (!_finished && logged.isNotEmpty) {
      final log = SessionLog(DateTime.now(), List.of(logged));
      final ex = e;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => app.logSession(ex, log));
    }
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  void _logSet() {
    if (!_valid) return;
    HapticFeedback.mediumImpact();
    setState(() => logged.add(SetEntry(_w!, _r!)));
    // Rest before the next working set, not after the last one.
    if (e.restSeconds > 0 && logged.length < e.sets) {
      restTimer.start(e.restSeconds);
    }
  }

  void _finish() {
    if (logged.isEmpty) return;
    _finished = true;
    restTimer.stop();
    HapticFeedback.heavyImpact();
    Navigator.pop(context, SessionLog(DateTime.now(), List.of(logged)));
  }

  void _bumpWeight(int dir) {
    final w = (_w ?? 0) + dir * _step;
    setState(() => _weight.text = fmtW(w < 0 ? 0 : w));
  }

  void _bumpReps(int dir) {
    final r = (_r ?? 0) + dir;
    setState(() => _reps.text = '${r < 1 ? 1 : r}');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Log ${e.name}', style: display(20)),
          const SizedBox(height: 4),
          Text('Target: ${e.sets} × ${e.repMin}–${e.repMax}',
              style: body(size: 13, color: AppColors.secondary)),
          const SizedBox(height: 16),
          RecChip(rec),
          if (logged.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (var i = 0; i < logged.length; i++) _doneRow(i),
          ],
          const RestTimerBar(margin: EdgeInsets.only(top: 8)),
          const SizedBox(height: 16),
          _currentSet(),
          const SizedBox(height: 16),
          if (!_targetDone) ...[
            FilledButton(
              onPressed: _valid ? _logSet : null,
              child: Text('Log set $_next'),
            ),
            if (logged.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _finish,
                child: const Text('Finish exercise'),
              ),
            ],
          ] else ...[
            FilledButton(
              onPressed: _finish,
              child: const Text('Finish exercise'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _valid ? _logSet : null,
              child: const Text('Log an extra set'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _doneRow(int i) {
    final s = logged[i];
    final maxed = s.reps >= e.repMax;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        height: 44,
        padding: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(R.control),
        ),
        child: Row(children: [
          Icon(Icons.check_circle_rounded,
              size: 18, color: maxed ? AppColors.accent : AppColors.secondary),
          const SizedBox(width: 12),
          Text('Set ${i + 1}', style: label(color: AppColors.secondary)),
          const Spacer(),
          Text('${fmtW(s.weight)} kg × ${s.reps}',
              style: mono(15, color: maxed ? AppColors.accent : AppColors.text)),
          IconButton(
            tooltip: 'Remove set',
            onPressed: () => setState(() => logged.removeAt(i)),
            icon: const Icon(Icons.close_rounded, size: 18),
            color: AppColors.muted,
          ),
        ]),
      ),
    );
  }

  Widget _currentSet() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(R.card),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _targetDone ? 'Set $_next · extra' : 'Set $_next of ${e.sets}',
              style: label(color: AppColors.text, size: 15),
            ),
            const SizedBox(height: 12),
            _numRow('kg', _weight, _bumpWeight, decimal: true),
            const SizedBox(height: 8),
            _numRow('Reps', _reps, _bumpReps),
          ],
        ),
      );

  Widget _numRow(String name, TextEditingController c, void Function(int) bump,
          {bool decimal = false}) =>
      Row(children: [
        SizedBox(
          width: 48,
          child: Text(name, style: label(color: AppColors.secondary)),
        ),
        _stepBtn(Icons.remove_rounded, () => bump(-1)),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: c,
            textAlign: TextAlign.center,
            style: mono(20),
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                  decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')),
            ],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
        const SizedBox(width: 8),
        _stepBtn(Icons.add_rounded, () => bump(1)),
      ]);

  Widget _stepBtn(IconData i, VoidCallback onTap) => SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(R.control),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          icon: Icon(i, size: 18, color: AppColors.text),
        ),
      );
}
