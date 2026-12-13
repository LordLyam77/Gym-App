import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'analysis_screen.dart';
import 'cardio.dart';
import 'settings_screen.dart';
import 'exercise_screen.dart';
import 'models.dart';
import 'overload.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int day = DateTime.now().weekday;

  DayPlan get plan => app.days[day]!;

  Future<void> _addExercise() async {
    final e = await showAppSheet<Exercise>(context, const ExerciseForm());
    if (e != null) app.addExercise(day, e);
  }

  Future<void> _renameDay() async {
    final ctrl = TextEditingController(text: plan.name);
    const presets = [
      'Push', 'Pull', 'Legs', 'Upper', 'Lower', 'Full Body', //
      'Chest & Back', 'Shoulders & Arms', 'Rest',
    ];
    final name = await showAppSheet<String>(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${weekdayNames[day - 1]} split', style: display(20)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              style: body(),
              decoration: const InputDecoration(hintText: 'e.g. Push'),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (ctx) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in presets)
                    ActionChip(
                      label: Text(p),
                      onPressed: () => Navigator.pop(ctx, p),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (ctx) => FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
    if (name != null) app.renameDay(day, name == 'Rest' ? '' : name);
  }

  Future<void> _copyFrom() async {
    final from = await showAppSheet<int>(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Copy a day', style: display(20)),
            const SizedBox(height: 12),
            for (var d = 1; d <= 7; d++)
              if (d != day && !app.days[d]!.isRest)
                Builder(
                  builder: (ctx) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(app.days[d]!.title,
                        style: label(color: AppColors.text, size: 15)),
                    subtitle: Text(
                        '${weekdayNames[d - 1]} · ${app.days[d]!.exercises.length} exercises'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(ctx, d),
                  ),
                ),
          ],
        ),
      ),
    );
    if (from != null) app.copyDay(from, day);
  }

  void _exerciseActions(Exercise e) {
    showAppSheet<void>(
      context,
      Builder(
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(e.name, style: display(20)),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_rounded),
                title: const Text('Edit'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final r = await showAppSheet<Exercise>(
                      context, ExerciseForm(existing: e));
                  if (r != null) app.updateExercise();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.red),
                title: Text('Delete', style: body(color: AppColors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  _delete(e);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _delete(Exercise e) {
    final d = day;
    final index = app.days[d]!.exercises.indexOf(e);
    app.deleteExercise(d, e);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text('${e.name} deleted'),
        action: SnackBarAction(
            label: 'Undo', onPressed: () => app.insertExercise(d, index, e)),
      ));
  }

  void _about() => showAppSheet<void>(context, const _AboutSheet());

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final p = plan;
        final ready =
            p.exercises.where((e) => recommend(e).isOverload).length;
        return Scaffold(
          floatingActionButton: p.isRest
              ? null
              : FloatingActionButton.extended(
                  onPressed: _addExercise,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Exercise'),
                ),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverToBoxAdapter(child: _weekStrip()),
                SliverToBoxAdapter(child: _dayHeader(p, ready)),
                if (cardioEnabled && app.cardioDays.contains(day))
                  SliverToBoxAdapter(child: CardioCard(weekday: day)),
                if (p.isRest)
                  SliverFillRemaining(
                      hasScrollBody: false, child: _restState(p))
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverReorderableList(
                      itemCount: p.exercises.length,
                      onReorderItem: (a, b) => app.reorder(day, a, b),
                      itemBuilder: (context, i) {
                        final e = p.exercises[i];
                        return ReorderableDelayedDragStartListener(
                          key: ValueKey(e.id),
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _ExerciseCard(
                              exercise: e,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ExerciseScreen(
                                      exercise: e, day: day),
                                ),
                              ),
                              onMore: () => _exerciseActions(e),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(child: _credits()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header() => SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          child: Row(
            children: [
              Dot(AppColors.accent),
              const SizedBox(width: 8),
              Text('OVERLOAD',
                  style: display(17, weight: FontWeight.w600, spacing: 1)),
              const Spacer(),
              IconButton(
                tooltip: 'Progress analysis',
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AnalysisScreen())),
                icon: const Icon(Icons.insights_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen())),
                icon: const Icon(Icons.settings_outlined, size: 20),
              ),
              IconButton(
                onPressed: _about,
                icon: const Icon(Icons.info_outline_rounded, size: 20),
              ),
            ],
          ),
        ),
      );

  Widget _weekStrip() {
    final today = DateTime.now().weekday;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Row(
        children: List.generate(7, (i) {
          final d = i + 1;
          final p = app.days[d]!;
          final sel = d == day;
          final tag = p.isRest
              ? 'Rest'
              : (p.title.length > 4 ? p.title.substring(0, 4) : p.title);
          final fg = sel ? AppColors.onAccent : AppColors.text;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => day = d);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: ease,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: sel ? AppColors.accent : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: sel ? AppColors.accent : AppColors.border),
                ),
                child: Column(
                  children: [
                    Text(weekdayShort[i][0], style: display(15, color: fg)),
                    const SizedBox(height: 4),
                    Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: label(
                        size: 11,
                        color: sel
                            ? AppColors.onAccent.withValues(alpha: 0.7)
                            : (p.isRest ? AppColors.step : AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (d != today && cardioEnabled && app.cardioDays.contains(d))
                      Icon(Icons.directions_run_rounded,
                          size: 10,
                          color: sel ? AppColors.onAccent : AppColors.muted)
                    else
                      Dot(
                        d == today
                            ? (sel ? AppColors.onAccent : AppColors.text)
                            : Colors.transparent,
                        size: 4,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _dayHeader(DayPlan p, int ready) {
    final isToday = day == DateTime.now().weekday;
    final n = p.exercises.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isToday ? 'Today · ' : ''}${weekdayNames[day - 1]}',
                  style: label(),
                ),
                const SizedBox(height: 8),
                Text(p.title, style: display(36)),
                if (!p.isRest) ...[
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '$n exercise${n == 1 ? '' : 's'}'),
                      if (ready > 0)
                        TextSpan(
                            text: '  ·  $ready ready to overload',
                            style: label(color: AppColors.accent)),
                    ]),
                    style: body(size: 13, color: AppColors.secondary),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              fixedSize: const Size(40, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(R.control),
                side: const BorderSide(color: AppColors.border),
              ),
            ),
            onPressed: _renameDay,
            icon: const Icon(Icons.edit_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _restState(DayPlan p) {
    final canCopy =
        app.days.entries.any((en) => en.key != day && !en.value.isRest);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(
        children: [
          Panel(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bedtime_rounded,
                      color: AppColors.secondary, size: 24),
                ),
                const SizedBox(height: 16),
                Text('Recovery is where you grow', style: display(20)),
                const SizedBox(height: 8),
                Text(
                  'No exercises planned. Add some to turn this into a training day.',
                  textAlign: TextAlign.center,
                  style: body(size: 13, color: AppColors.secondary, height: 1.4),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _addExercise,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add exercise'),
                ),
                if (canCopy) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _copyFrom,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copy from another day'),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          _credits(),
        ],
      ),
    );
  }

  Widget _credits() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 96),
        child: Center(
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Made with '),
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.favorite_rounded,
                    size: 12, color: AppColors.muted),
              ),
              const TextSpan(text: ' by '),
              TextSpan(
                  text: 'Lyam & Claude',
                  style: label(color: AppColors.secondary, size: 12)),
            ]),
            style: body(size: 12, color: AppColors.muted),
          ),
        ),
      );
}

class _ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onTap;
  final VoidCallback onMore;
  const _ExerciseCard(
      {required this.exercise, required this.onTap, required this.onMore});

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final rec = recommend(e);
    final last = e.history.isEmpty ? null : e.history.last;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.card),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onMore,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.name, style: display(17))),
                  Text('${e.sets}×${e.repMin}–${e.repMax}',
                      style: mono(12,
                          color: AppColors.muted, weight: FontWeight.w400)),
                  IconButton(
                    onPressed: onMore,
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppColors.muted),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (last != null) ...[
                      Text(
                        'Last  ${fmtW(last.topWeight)} kg  ×  ${last.sets.map((s) => s.reps).join(' · ')}',
                        style: body(size: 13, color: AppColors.secondary),
                      ),
                      const SizedBox(height: 12),
                      RepLadder.of(e),
                    ],
                    const SizedBox(height: 12),
                    RecChip(rec),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutSheet extends StatelessWidget {
  const _AboutSheet();

  @override
  Widget build(BuildContext context) {
    Widget step(IconData i, String t, String d) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(i, size: 18, color: AppColors.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t, style: label(color: AppColors.text, size: 15)),
                    const SizedBox(height: 4),
                    Text(d,
                        style: body(
                            size: 13, color: AppColors.secondary, height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Dot(AppColors.accent),
            const SizedBox(width: 8),
            Text('OVERLOAD',
                style: display(20, weight: FontWeight.w600, spacing: 1)),
          ]),
          const SizedBox(height: 8),
          Text('Progressive overload, simplified.',
              style: body(color: AppColors.secondary)),
          const SizedBox(height: 24),
          step(Icons.add_circle_outline_rounded, 'Add reps',
              'Keep the weight and add a rep or two each session, inside your rep range.'),
          step(Icons.trending_up_rounded, 'Overload',
              'Hit the top of the range on every set and the app tells you to add weight.'),
          step(Icons.south_rounded, 'Deload',
              'Stuck for three sessions? Drop ~10% and build back up stronger.'),
          const SizedBox(height: 8),
          Panel(
            color: AppColors.surface2,
            child: Row(
              children: [
                const Icon(Icons.favorite_rounded,
                    color: AppColors.muted, size: 18),
                const SizedBox(width: 12),
                Text('Created by ', style: body(color: AppColors.secondary)),
                Text('Lyam & Claude', style: label(color: AppColors.text, size: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
