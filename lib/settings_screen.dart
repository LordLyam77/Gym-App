import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'cardio.dart';
import 'overload.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Preset accents, all bright enough to read on the graphite ramp.
/// Amber and red are left out: they already mean "hold" and "deload".
const accentPresets = <(String, Color)>[
  ('Lime', AppColors.defaultAccent),
  ('Mint', Color(0xFF4FE3A1)),
  ('Aqua', Color(0xFF4CD3E0)),
  ('Blue', Color(0xFF6C9EFF)),
  ('Violet', Color(0xFFA78BFA)),
  ('Pink', Color(0xFFF17EB8)),
  ('Coral', Color(0xFFFF7A59)),
  ('Chalk', Color(0xFFEDEDED)),
];

String hexOf(Color c) =>
    (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

Color? parseHex(String s) {
  final h = s.replaceAll('#', '').trim();
  if (h.length != 6) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

/// Marks every element dirty so const widgets pick up the new accent too.
void _repaintAll() {
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(mark);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _hex = TextEditingController(text: hexOf(AppColors.accent));
  late double _hue = HSVColor.fromColor(AppColors.accent).hue;

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _apply(Color c, {bool fromHex = false, bool fromHue = false}) {
    app.setAccent(c);
    if (!fromHex) _hex.text = hexOf(c);
    if (!fromHue) _hue = HSVColor.fromColor(c).hue;
    setState(() {});
    _repaintAll();
  }

  Color _fromHue(double h) => HSVColor.fromAHSV(1, h, 0.68, 0.95).toColor();

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('Settings', style: display(34)),
          const SizedBox(height: 32),
          Text('Accent colour', style: label(color: AppColors.text, size: 15)),
          const SizedBox(height: 4),
          Text('Used for overload advice, the selected day and maxed sets.',
              style: body(size: 13, color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 16),
          _preview(accent),
          const SizedBox(height: 24),
          Text('Presets', style: label()),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (name, c) in accentPresets) _swatch(name, c, accent),
            ],
          ),
          const SizedBox(height: 24),
          Text('Custom', style: label()),
          const SizedBox(height: 12),
          _HueBar(
            hue: _hue,
            onChanged: (h) {
              _hue = h;
              _apply(_fromHue(h), fromHue: true);
            },
          ),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(R.control),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _hex,
                style: mono(17),
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F]')),
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  prefixText: '#  ',
                  prefixStyle: mono(17, color: AppColors.muted),
                  hintText: 'C2EC4E',
                ),
                onChanged: (s) {
                  final c = parseHex(s);
                  if (c != null) _apply(c, fromHex: true);
                },
              ),
            ),
          ]),
          const SizedBox(height: 16),
          if (accent.toARGB32() != AppColors.defaultAccent.toARGB32())
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _apply(AppColors.defaultAccent),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset to lime'),
              ),
            ),
          if (cardioEnabled) ...[
            const SizedBox(height: 32),
            const CardioDaysPicker(),
          ],
        ],
      ),
    );
  }

  /// A small sample of where the accent shows up.
  Widget _preview(Color accent) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('62.5', style: display(40, color: accent)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('kg', style: body(color: AppColors.muted)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const RepLadder(reps: [12, 12, 12], sets: 3, repMax: 12),
            const SizedBox(height: 16),
            const RecChip(Recommendation(
              RecType.increase,
              'Time to overload',
              'You hit 3×12 at 60 kg. Add 2.5 kg next session.',
              62.5,
              8,
            )),
          ],
        ),
      );

  Widget _swatch(String name, Color c, Color current) {
    final selected = c.toARGB32() == current.toARGB32();
    return Tooltip(
      message: name,
      child: Semantics(
        button: true,
        selected: selected,
        label: name,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            _apply(c);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: ease,
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.text : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              child: selected
                  ? Icon(Icons.check_rounded,
                      size: 18,
                      color: c.computeLuminance() > 0.35
                          ? AppColors.bg
                          : AppColors.text)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Drag along the rainbow to pick any hue.
class _HueBar extends StatelessWidget {
  final double hue;
  final ValueChanged<double> onChanged;
  const _HueBar({required this.hue, required this.onChanged});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        void at(Offset p) => onChanged((p.dx / w).clamp(0.0, 1.0) * 359);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => at(d.localPosition),
          onHorizontalDragUpdate: (d) => at(d.localPosition),
          child: SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(colors: [
                      for (var h = 0; h <= 360; h += 30)
                        HSVColor.fromAHSV(1, h % 360, 0.68, 0.95).toColor(),
                    ]),
                  ),
                ),
                Positioned(
                  left: (hue / 359 * w - 12).clamp(0.0, w - 24),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: HSVColor.fromAHSV(1, hue, 0.68, 0.95).toColor(),
                      border: Border.all(color: AppColors.text, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      });
}
