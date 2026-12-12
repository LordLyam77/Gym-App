import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'overload.dart';
import 'rest_timer.dart';
import 'theme.dart';

/// Raised card: one surface step plus a hairline. No glow, no gradient.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.color = AppColors.surface});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(R.card),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

/// Small status dot, the only place a recommendation shows its colour.
class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 8});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// Signature detail: one thin track per working set, filled toward the top
/// of the rep range. A set that reached the top turns lime.
class RepLadder extends StatelessWidget {
  final List<int> reps;
  final int sets;
  final int repMax;
  const RepLadder(
      {super.key, required this.reps, required this.sets, required this.repMax});

  factory RepLadder.of(Exercise e) => RepLadder(
        reps: e.history.isEmpty
            ? const []
            : e.history.last.sets
                .where((s) => s.weight == e.history.last.topWeight)
                .map((s) => s.reps)
                .toList(),
        sets: e.sets,
        repMax: e.repMax,
      );

  @override
  Widget build(BuildContext context) {
    final n = max(sets, reps.length);
    return Row(
      children: [
        for (var i = 0; i < n; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _track(i < reps.length ? reps[i] : 0)),
        ],
      ],
    );
  }

  Widget _track(int r) {
    final f = repMax == 0 ? 0.0 : (r / repMax).clamp(0.0, 1.0);
    final maxed = r >= repMax && r > 0;
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(2),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: f,
        child: Container(
          decoration: BoxDecoration(
            color: maxed ? AppColors.accent : AppColors.secondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

/// Recommendation row shown on exercise cards and in the log sheet.
class RecChip extends StatelessWidget {
  final Recommendation rec;
  const RecChip(this.rec, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(R.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Dot(rec.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rec.title,
                    style: label(
                        color: rec.isOverload
                            ? AppColors.accent
                            : AppColors.text)),
                const SizedBox(height: 4),
                Text(rec.detail,
                    style: body(
                        size: 13, color: AppColors.secondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// − value + control.
class NumberStepper extends StatelessWidget {
  final String title;
  final String? caption; // label shown above, for narrow layouts
  final int value;
  final int minValue;
  final int maxValue;
  final int step;
  final String Function(int)? format;
  final ValueChanged<int> onChanged;
  const NumberStepper(
      {super.key,
      required this.title,
      this.caption,
      required this.value,
      required this.onChanged,
      this.minValue = 1,
      this.maxValue = 50,
      this.step = 1,
      this.format});

  @override
  Widget build(BuildContext context) => caption == null
      ? _box()
      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(caption!, style: label(size: 12, color: AppColors.muted)),
          ),
          _box(),
        ]);

  Widget _box() => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(R.control),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Expanded(
                child: Text(title,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: body(color: AppColors.secondary))),
            _btn(Icons.remove_rounded,
                value > minValue
                    ? () => onChanged(max(minValue, value - step))
                    : null),
            SizedBox(
              width: format == null ? 32 : 56,
              child: Text(format?.call(value) ?? '$value',
                  textAlign: TextAlign.center, style: mono(17)),
            ),
            _btn(Icons.add_rounded,
                value < maxValue
                    ? () => onChanged(min(maxValue, value + step))
                    : null),
          ],
        ),
      );

  Widget _btn(IconData i, VoidCallback? f) => IconButton(
        onPressed: f,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        icon: Icon(i, size: 18),
        color: AppColors.text,
        disabledColor: AppColors.step,
      );
}

/// Line chart. With [grid] it is the main chart: hairline grid, muted mono
/// labels, a faint fill. Without it, a quiet neutral sparkline.
class ProgressChart extends StatelessWidget {
  final List<double> values;
  final double height;
  final bool grid;
  final Color? color;
  const ProgressChart(this.values,
      {super.key,
      this.height = 160,
      this.grid = true,
      this.color});

  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: _ChartPainter(values, grid, color ?? AppColors.accent),
      size: Size(double.infinity, height));
}

class _ChartPainter extends CustomPainter {
  final List<double> v;
  final bool grid;
  final Color color;
  _ChartPainter(this.v, this.grid, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final lo = v.reduce(min), hi = v.reduce(max);
    final span = (hi - lo) == 0 ? 1 : (hi - lo);
    final padY = grid ? 12.0 : 4.0;
    final left = grid ? 40.0 : 0.0; // room for axis labels
    final w = size.width - left - (grid ? 4 : 0);
    Offset pt(int i) => Offset(
          left + w * i / (v.length - 1),
          padY + (size.height - padY * 2) * (1 - (v[i] - lo) / span),
        );

    if (grid) {
      final g = Paint()
        ..color = AppColors.border
        ..strokeWidth = 1;
      for (var i = 0; i < 3; i++) {
        final y = padY + (size.height - padY * 2) * i / 2;
        canvas.drawLine(Offset(left, y), Offset(size.width, y), g);
        final value = hi - (hi - lo) * i / 2;
        final tp = TextPainter(
          text: TextSpan(text: fmtW(value), style: mono(12, color: AppColors.muted, weight: FontWeight.w400)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(0, y - tp.height / 2));
      }
    }

    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      final p0 = pt(i - 1), p1 = pt(i);
      final cx = (p0.dx + p1.dx) / 2;
      line.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    if (grid) {
      final area = Path.from(line)
        ..lineTo(pt(v.length - 1).dx, size.height)
        ..lineTo(left, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.12), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = grid ? 2 : 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(pt(v.length - 1), grid ? 4 : 2.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.v != v || old.color != color;
}

// ───────────────────────── Sheets ─────────────────────────

Future<T?> showAppSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: max(MediaQuery.of(ctx).viewInsets.bottom,
                MediaQuery.of(ctx).viewPadding.bottom)),
        child: child,
      ),
    );

/// Sheet title + consistent gaps between form groups.
const _gapGroup = SizedBox(height: 24);
const _gapLabel = SizedBox(height: 8);

/// Create or edit an exercise. Returns the exercise, or null if cancelled.
class ExerciseForm extends StatefulWidget {
  final Exercise? existing;
  const ExerciseForm({super.key, this.existing});

  @override
  State<ExerciseForm> createState() => _ExerciseFormState();
}

class _ExerciseFormState extends State<ExerciseForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late int sets = widget.existing?.sets ?? 3;
  late int repMin = widget.existing?.repMin ?? 8;
  late int repMax = widget.existing?.repMax ?? 12;
  late double inc = widget.existing?.increment ?? 2.5;
  late int rest = widget.existing?.restSeconds ?? 90;
  late bool customInc = !_incs.contains(inc);
  final _incCtrl = TextEditingController();
  final _incFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (customInc) _incCtrl.text = fmtW(inc);
    if (rest > 0) _lastRest = rest;
  }

  void _pickCustom() {
    setState(() {
      customInc = true;
      // Start from the current step so it's easy to tweak.
      if (_incCtrl.text.isEmpty && inc > 0) _incCtrl.text = fmtW(inc);
      inc = double.tryParse(_incCtrl.text.replaceAll(',', '.')) ?? 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _incFocus.requestFocus();
      _incCtrl.selection =
          TextSelection(baseOffset: 0, extentOffset: _incCtrl.text.length);
    });
  }

  static const _incs = [1.0, 1.25, 2.5, 5.0];
  static const _ranges = [(3, 5), (6, 8), (8, 12), (12, 15)];
  int _lastRest = 90; // restored when the timer is switched back on

  @override
  void dispose() {
    _name.dispose();
    _incCtrl.dispose();
    _incFocus.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty && (!customInc || inc > 0);

  void _save() {
    final name = _name.text.trim();
    if (!_valid) return;
    final e = widget.existing ?? Exercise(name: name);
    e
      ..name = name
      ..sets = sets
      ..repMin = repMin
      ..repMax = repMax
      ..increment = inc
      ..restSeconds = rest;
    Navigator.pop(context, e);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.existing == null ? 'New exercise' : 'Edit exercise',
              style: display(20)),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: widget.existing == null,
            textCapitalization: TextCapitalization.words,
            style: body(),
            decoration: const InputDecoration(
                hintText: 'e.g. Bench Press',
                prefixIcon: Icon(Icons.fitness_center_rounded, size: 18)),
            onSubmitted: (_) => _save(),
          ),
          _gapGroup,
          Text('Working sets', style: label()),
          _gapLabel,
          NumberStepper(
              title: 'Sets',
              value: sets,
              maxValue: 10,
              onChanged: (v) => setState(() => sets = v)),
          _gapGroup,
          Text('Rep range', style: label()),
          _gapLabel,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in _ranges)
                ChoiceChip(
                  label: Text('${r.$1}–${r.$2}'),
                  selected: repMin == r.$1 && repMax == r.$2,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    repMin = r.$1;
                    repMax = r.$2;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: NumberStepper(
                  title: '',
                  caption: 'Min',
                  value: repMin,
                  maxValue: repMax,
                  onChanged: (v) => setState(() => repMin = v)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: NumberStepper(
                  title: '',
                  caption: 'Max',
                  value: repMax,
                  minValue: repMin,
                  maxValue: 30,
                  onChanged: (v) => setState(() => repMax = v)),
            ),
          ]),
          _gapGroup,
          Text('Overload step (kg)', style: label()),
          _gapLabel,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in _incs)
                ChoiceChip(
                  label: Text('+${fmtW(i)}'),
                  selected: !customInc && inc == i,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    customInc = false;
                    inc = i;
                  }),
                ),
              ChoiceChip(
                avatar: Icon(Icons.edit_rounded,
                    size: 16,
                    color: customInc ? AppColors.bg : AppColors.secondary),
                label: const Text('Custom'),
                selected: customInc,
                showCheckmark: false,
                onSelected: (_) => _pickCustom(),
              ),
            ],
          ),
          if (customInc) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _incCtrl,
              focusNode: _incFocus,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              style: mono(17),
              decoration: const InputDecoration(
                hintText: 'e.g. 0.5, 3, 7.5',
                prefixText: '+ ',
                suffixText: 'kg',
              ),
              onChanged: (v) => setState(() =>
                  inc = double.tryParse(v.replaceAll(',', '.')) ?? 0),
            ),
          ],
          _gapLabel,
          Text(
            inc > 0
                ? 'When you hit $repMax reps on all $sets sets, the app tells you to add ${fmtW(inc)} kg.'
                : 'Enter how many kg to add when you overload.',
            style: body(size: 13, color: AppColors.muted, height: 1.4),
          ),
          _gapGroup,
          Row(children: [
            Expanded(child: Text('Rest timer', style: label())),
            Switch(
              value: rest > 0,
              onChanged: (on) => setState(() {
                if (on) {
                  rest = _lastRest;
                } else {
                  _lastRest = rest;
                  rest = 0;
                }
              }),
            ),
          ]),
          if (rest > 0) ...[
            _gapLabel,
            NumberStepper(
              title: 'Rest between sets',
              value: rest,
              minValue: 15,
              maxValue: 600,
              step: 15,
              format: fmtClock,
              onChanged: (v) => setState(() => rest = v),
            ),
          ],
          _gapLabel,
          Text(
            rest > 0
                ? 'Starts after each logged set. Steps of 15s.'
                : 'No countdown between sets.',
            style: body(size: 13, color: AppColors.muted, height: 1.4),
          ),
          _gapGroup,
          ListenableBuilder(
            listenable: _name,
            builder: (_, _) => FilledButton(
              onPressed: _valid ? _save : null,
              child: Text(widget.existing == null ? 'Add exercise' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }
}

