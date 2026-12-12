import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'analysis.dart';
import 'exercise_screen.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

String fmtVol(double v) => v >= 10000
    ? '${(v / 1000).toStringAsFixed(1)}t'
    : '${v.round()} kg';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final o = Overview.of(app.days);
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
                20, 0, 20, 40 + MediaQuery.paddingOf(context).bottom),
            children: [
              Text('Analysis', style: label()),
              const SizedBox(height: 8),
              Text('Your progress', style: display(36)),
              const SizedBox(height: 24),
              if (o.totalSessions == 0)
                _empty()
              else ...[
                _tiles(o),
                const SizedBox(height: 8),
                _VolumeChart(o),
                const SizedBox(height: 8),
                _insights(o),
                const SizedBox(height: 32),
                Text('Lifts · most improved first', style: label()),
                const SizedBox(height: 8),
                for (final s in o.stats) _LiftRow(s),
                const SizedBox(height: 8),
                Text(
                  'Strength % uses estimated 1-rep max (Epley), so adding weight and adding reps both count as progress.',
                  style: body(size: 12, color: AppColors.muted, height: 1.4),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _empty() => Panel(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
                color: AppColors.surface2, shape: BoxShape.circle),
            child: const Icon(Icons.insights_rounded,
                color: AppColors.secondary, size: 24),
          ),
          const SizedBox(height: 16),
          Text('Nothing to analyse yet', style: display(20)),
          const SizedBox(height: 8),
          Text(
            'Log a few sessions and this page will show your strength trends, weekly volume and personal records.',
            textAlign: TextAlign.center,
            style: body(size: 13, color: AppColors.secondary, height: 1.4),
          ),
        ]),
      );

  /// One lead figure, then a compact strip of three supporting numbers.
  Widget _tiles(Overview o) {
    final avg = o.avgStrengthPct;
    final avgColor = avg == null
        ? AppColors.text
        : (avg >= 0 ? AppColors.accent : AppColors.red);
    return Column(children: [
      Panel(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Strength', style: label()),
                  const SizedBox(height: 4),
                  Text('avg. across lifts',
                      style: body(size: 12, color: AppColors.muted)),
                ],
              ),
            ),
            Text(
              avg == null
                  ? '—'
                  : '${avg >= 0 ? '+' : ''}${avg.toStringAsFixed(1)}%',
              style: display(40, color: avgColor),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Panel(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: IntrinsicHeight(
          child: Row(children: [
            _Tile('PRs', '${o.prsLast30}', 'last 30 days'),
            const VerticalDivider(width: 1, color: AppColors.border),
            _Tile('This week', fmtVol(o.thisWeek),
                'so far · last week ${fmtVol(o.lastWeek)}'),
            const VerticalDivider(width: 1, color: AppColors.border),
            _Tile('Sessions', '${o.totalSessions}',
                '${o.activeWeeksOf4}/4 weeks active'),
          ]),
        ),
      ),
    ]);
  }

  Widget _insights(Overview o) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Insights', style: label()),
            const SizedBox(height: 16),
            for (var k = 0; k < o.insights.length; k++)
              Padding(
                padding: EdgeInsets.only(
                    bottom: k == o.insights.length - 1 ? 0 : 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(o.insights[k].icon,
                          size: 18, color: AppColors.secondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(o.insights[k].text,
                          style: body(size: 15, height: 1.4)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _Tile extends StatelessWidget {
  final String title, value, sub;
  const _Tile(this.title, this.value, this.sub);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: label(size: 12, color: AppColors.muted)),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: mono(20)),
              ),
              const SizedBox(height: 4),
              Text(sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: body(size: 12, color: AppColors.muted, height: 1.3)),
            ],
          ),
        ),
      );
}

class _VolumeChart extends StatelessWidget {
  final Overview o;
  const _VolumeChart(this.o);

  @override
  Widget build(BuildContext context) {
    final data = o.weeklyVolume;
    final top = max(1.0, data.map((d) => d.$2).reduce(max));
    final last = data.length - 1;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Weekly volume', style: label()),
            const Spacer(),
            Text('kg × reps',
                style: mono(12, color: AppColors.muted, weight: FontWeight.w400)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            height: 128,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (data[i].$2 > 0)
                            FittedBox(
                              child: Text(
                                fmtVol(data[i].$2).replaceAll(' kg', ''),
                                style: mono(11,
                                    weight: FontWeight.w400,
                                    color: i == last
                                        ? AppColors.text
                                        : AppColors.muted),
                              ),
                            ),
                          const SizedBox(height: 4),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(
                                milliseconds: 400 + min(i, 5) * 40),
                            curve: ease,
                            builder: (_, t, child) => Transform(
                              alignment: Alignment.bottomCenter,
                              transform: Matrix4.diagonal3Values(1, t, 1),
                              child: child,
                            ),
                            child: Container(
                              height: max(4.0, 96 * data[i].$2 / top),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: i == last
                                    ? AppColors.accent
                                    : (data[i].$2 > 0
                                        ? AppColors.step
                                        : AppColors.surface2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: Text(
                    i == last
                        ? 'Now'
                        : '${data[i].$1.day}/${data[i].$1.month}',
                    textAlign: TextAlign.center,
                    style: mono(11,
                        weight: FontWeight.w400,
                        color: i == last ? AppColors.text : AppColors.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiftRow extends StatelessWidget {
  final ExerciseStats s;
  const _LiftRow(this.s);

  @override
  Widget build(BuildContext context) {
    final (statusText, statusColor) = s.status;
    final pct = s.strengthPct;
    final pctColor = !s.hasTrend
        ? AppColors.muted
        : (pct >= 0 ? AppColors.text : AppColors.red);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.card),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) =>
                  ExerciseScreen(exercise: s.exercise, day: s.day))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.exercise.name, style: display(17)),
                        const SizedBox(height: 4),
                        Text(
                          '${weekdayNames[s.day - 1].substring(0, 3)} · ${app.days[s.day]!.title}',
                          style: body(size: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    s.hasTrend
                        ? '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%'
                        : '—',
                    style: mono(20, color: pctColor),
                  ),
                ]),
                if (s.hasTrend) ...[
                  const SizedBox(height: 12),
                  ProgressChart(
                    s.exercise.history.map((h) => h.best1RM).toList(),
                    height: 40,
                    grid: false,
                    color: pct >= 0 ? AppColors.secondary : AppColors.red,
                  ),
                ],
                const SizedBox(height: 12),
                Row(children: [
                  Dot(statusColor, size: 6),
                  const SizedBox(width: 8),
                  Text(statusText,
                      style: label(size: 12, color: AppColors.secondary)),
                  const Spacer(),
                  if (s.sessions > 0)
                    Text(
                      s.hasTrend
                          ? '${fmtW(s.startWeight)} → ${fmtW(s.currentWeight)} kg'
                          : '${fmtW(s.currentWeight)} kg',
                      style: mono(12,
                          color: AppColors.muted, weight: FontWeight.w400),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
