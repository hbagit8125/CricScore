import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/scoreboard.dart';
import '../../core/ui/ui.dart';
import '../../data/providers.dart';
import '../scoring/correct_ball.dart';
import '../scoring/scoring_logic.dart';
import '../scoring/widgets/score_panels.dart';
import 'charts.dart';
import 'scorecard_text.dart';

/// The full scorecard: one tab per innings, then the charts.
class ScorecardScreen extends ConsumerWidget {
  const ScorecardScreen({super.key, required this.matchId});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(matchControllerProvider(matchId));
    final match = async.value;
    if (match == null) {
      return WaterScaffold(
        appBar: AppBar(),
        body: async.hasError
            ? const Center(child: Text('This match could not be opened.'))
            : const SizedBox.shrink(),
      );
    }
    final setup = match.setup;
    final innings = [
      for (final inn in match.state.innings)
        if (inn.openersOrBalls) inn,
    ];
    final result = match.state.result;
    final state = match.state;
    // Matches over days, or with breaks or substitutes, get a summary first.
    final summary =
        setup.rules.isTwoInnings ||
        state.stoppages.isNotEmpty ||
        state.substitutions.isNotEmpty;
    return DefaultTabController(
      length: innings.length + 1 + (summary ? 1 : 0),
      child: WaterScaffold(
        appBar: AppBar(
          title: Text(
            '${setup.teamA.name} v ${setup.teamB.name}',
            style: const TextStyle(fontSize: 18),
          ),
          actions: [
            TextButton(
              key: const Key('copyScorecard'),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.foreground,
              ),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: scorecardText(match)),
                );
                if (context.mounted) {
                  showMessage(
                    context,
                    'Scorecard copied. Paste it into any chat.',
                  );
                }
              },
              child: const Text('Copy'),
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            indicatorPadding: const EdgeInsets.symmetric(vertical: 4),
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              if (summary) const Tab(key: Key('summaryTab'), text: 'Summary'),
              for (final inn in innings) Tab(text: inningsLabel(match, inn)),
              const Tab(key: Key('chartsTab'), text: 'Charts'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (result != null)
              GlassPanel(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                radius: const Radius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Text(
                    result.describe(setup),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.colors.accent,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: TabBarView(
                children: [
                  if (summary) _Summary(match: match, innings: innings),
                  for (final inn in innings)
                    _InningsCard(
                      match: match,
                      innings: inn,
                      onBallTap: (ball) => correctBall(
                        context,
                        ref.read(matchControllerProvider(matchId).notifier),
                        match,
                        ball,
                      ),
                    ),
                  ChartsView(match: match),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Lions" or "Lions 2nd inns" or "Lions super over".
String inningsLabel(Match match, InningsState inn) {
  final name = match.setup.team(inn.battingTeamId).name;
  if (inn.kind == InningsKind.superOver) return '$name super over';
  if (!match.setup.rules.isTwoInnings) return name;
  final nth = match.state.innings
      .where(
        (i) => i.battingTeamId == inn.battingTeamId && i.number <= inn.number,
      )
      .length;
  return '$name ${nth == 1 ? '1st' : '2nd'} inns';
}

extension on InningsState {
  /// Worth a tab: the innings has started.
  bool get openersOrBalls => batters.isNotEmpty || runs > 0 || isClosed;
}

class _InningsCard extends StatelessWidget {
  const _InningsCard({
    required this.match,
    required this.innings,
    required this.onBallTap,
  });

  final Match match;
  final InningsState innings;
  final ValueChanged<DeliveryRecord> onBallTap;

  @override
  Widget build(BuildContext context) {
    final inn = innings;
    final setup = match.setup;
    final nameOf = nameLookup(setup);
    final colors = context.colors;
    final batted = inn.batters.map((b) => b.playerId).toSet();
    final yetToBat = [
      for (final id in playingIds(match.state, inn.battingTeamId))
        if (!batted.contains(id)) id,
    ];
    final e = inn.extras;
    final muted = TextStyle(color: colors.muted, fontSize: 14);
    return _Page(
      children: [
        const SizedBox(height: 8),
        GlassPanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: ScorePlates(
                    runs: inn.runs,
                    wickets: inn.wickets,
                    height: 64,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          oversLabel(inn),
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontWeight: FontWeight.w600,
                            fontSize: 22,
                            height: 1.15,
                            color: colors.foreground,
                          ),
                        ),
                        Text(
                          inn.endReason == InningsEndReason.declared
                              ? 'Declared'
                              : inn.target != null
                              ? 'Target ${inn.target}'
                              : 'Run rate ${inn.runRate.toStringAsFixed(2)}',
                          style: TextStyle(color: colors.muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Batting'),
        GlassRows(
          padding: _rowPadding,
          children: [
            _Table(
              header: const ['Batter', 'R', 'B', '4s', '6s', 'SR'],
              rows: [
                for (final b in inn.batters)
                  _Row(
                    key: Key('bat-${b.playerId}'),
                    title: nameOf(b.playerId),
                    subtitle: howOut(b, nameOf),
                    bold: b.status == BatterStatus.batting,
                    cells: [
                      '${b.runs}',
                      '${b.balls}',
                      '${b.fours}',
                      '${b.sixes}',
                      b.strikeRate.toStringAsFixed(0),
                    ],
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(),
            ),
            _Line(
              'Extras',
              '${e.total}',
              detail: [
                if (e.wides > 0) 'wd ${e.wides}',
                if (e.noBalls > 0) 'nb ${e.noBalls}',
                if (e.byes > 0) 'b ${e.byes}',
                if (e.legByes > 0) 'lb ${e.legByes}',
                if (e.penalty > 0) 'pen ${e.penalty}',
              ].join(', '),
            ),
            _Line(
              'Total',
              '${inn.runs}/${inn.wickets}',
              detail: oversLabel(inn),
              bold: true,
            ),
            if (yetToBat.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '${inn.isClosed ? 'Did not bat' : 'Yet to bat'}: '
                '${yetToBat.map(nameOf).join(', ')}',
                style: muted,
              ),
            ],
          ],
        ),
        if (inn.bowlers.isNotEmpty) ...[
          const SectionTitle('Bowling'),
          GlassRows(
            padding: _rowPadding,
            children: [
              _Table(
                header: const ['Bowler', 'O', 'M', 'R', 'W', 'Econ'],
                rows: [
                  for (final b in inn.bowlers)
                    _Row(
                      key: Key('bowl-${b.playerId}'),
                      title: nameOf(b.playerId),
                      subtitle: [
                        '${b.dots} ${b.dots == 1 ? 'dot' : 'dots'}',
                        if (b.wides > 0) '${b.wides} wd',
                        if (b.noBalls > 0) '${b.noBalls} nb',
                      ].join(', '),
                      cells: [
                        formatOvers(b.legalBalls, inn.ballsPerOver),
                        '${b.maidens}',
                        '${b.runs}',
                        '${b.wickets}',
                        b.economy(inn.ballsPerOver).toStringAsFixed(1),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ],
        if (inn.fallOfWickets.isNotEmpty) ...[
          const SectionTitle('Fall of wickets'),
          GlassRows(
            padding: _rowPadding,
            children: [
              for (final f in inn.fallOfWickets)
                _Line(
                  nameOf(f.batterId),
                  '${f.wicket}-${f.runs}',
                  detail: '${formatOvers(f.legalBalls, inn.ballsPerOver)} ov',
                ),
            ],
          ),
        ],
        if (inn.partnerships.isNotEmpty) ...[
          const SectionTitle('Partnerships'),
          GlassRows(
            padding: _rowPadding,
            children: [
              for (final p in inn.partnerships)
                _Line(
                  p.batterIds.map(nameOf).join(' and '),
                  '${p.runs} (${p.balls})',
                ),
            ],
          ),
        ],
        if (inn.overs.isNotEmpty) ...[
          const SectionTitle(
            'Overs',
            padding: EdgeInsets.fromLTRB(16, 26, 16, 0),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Text('Tap a ball to correct it.', style: muted),
          ),
          GlassRows(
            padding: _rowPadding,
            children: [
              for (final over in inn.overs.reversed)
                if (over.deliveries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Over ${over.number}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                over.bowlerIds.map(nameOf).join(', '),
                                overflow: TextOverflow.ellipsis,
                                style: muted,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${over.runs} ${over.runs == 1 ? 'run' : 'runs'}',
                              style: muted,
                            ),
                          ],
                        ),
                        Wrap(
                          children: [
                            for (final d in over.deliveries)
                              BallMark(
                                key: Key('ball-${d.eventIndex}'),
                                record: d,
                                rules: setup.rules,
                                onTap: () => onBallTap(d),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}

const _rowPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 10);

/// One tab: a scrolling page with room at the end for the home bar.
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Every innings total, the close of play each day, and substitutions.
class _Summary extends StatelessWidget {
  const _Summary({required this.match, required this.innings});

  final Match match;
  final List<InningsState> innings;

  @override
  Widget build(BuildContext context) {
    final state = match.state;
    final setup = match.setup;
    final nameOf = nameLookup(setup);
    final colors = context.colors;
    final bpo = setup.rules.ballsPerOver;
    String overs(int balls) =>
        bpo == 5 ? '$balls balls' : '${formatOvers(balls, bpo)} ov';
    Widget panel(List<Widget> children) =>
        GlassRows(padding: _rowPadding, children: children);
    return _Page(
      children: [
        const SizedBox(height: 16),
        panel([
          Text(
            [setup.rules.name, ?dayLabel(state)].join(', '),
            style: TextStyle(color: colors.muted),
          ),
          const SizedBox(height: 6),
          for (final inn in innings)
            _Line(
              key: Key('total-${inn.number}'),
              inningsLabel(match, inn),
              inningsScore(inn),
              detail: inn.endReason == InningsEndReason.forfeited
                  ? null
                  : oversLabel(inn),
              bold: true,
            ),
        ]),
        if (state.closeOfPlay.isNotEmpty) ...[
          const SectionTitle('Close of play'),
          panel([
            for (final s in state.closeOfPlay)
              _Line(
                'Day ${s.day}',
                '${setup.team(s.battingTeamId).name} ${s.runs}/${s.wickets}',
                detail: s.inningsClosed ? 'innings ended' : overs(s.legalBalls),
              ),
          ]),
        ],
        if (state.stoppages.any((s) => s.kind != StoppageKind.stumps)) ...[
          const SectionTitle('Breaks in play'),
          panel([
            for (final s in state.stoppages)
              if (s.kind != StoppageKind.stumps)
                _Line(
                  stoppageName(s.kind),
                  '${s.runs}/${s.wickets}',
                  detail: 'Day ${s.day}, ${overs(s.legalBalls)}',
                ),
          ]),
        ],
        if (state.substitutions.isNotEmpty) ...[
          const SectionTitle('Substitutes'),
          panel([
            for (final sub in state.substitutions)
              _Line(
                '${nameOf(sub.inPlayerId)} for ${nameOf(sub.outPlayerId)}',
                '',
                detail: switch (sub.reason) {
                  SubstitutionReason.concussion => 'concussion',
                  SubstitutionReason.impactPlayer => 'impact player',
                  SubstitutionReason.other => 'replacement',
                },
              ),
          ]),
        ],
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
    this.label,
    this.value, {
    super.key,
    this.detail,
    this.bold = false,
  });

  final String label;
  final String value;
  final String? detail;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final weight = bold ? FontWeight.w700 : FontWeight.w500;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Label and detail share the room on the left, the label getting
          // more when both are long; the value stays on the right.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  flex: 3,
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: weight),
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: Text(
                      detail!,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.colors.muted,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: weight,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row {
  const _Row({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.cells,
    this.bold = false,
  });

  final Key key;
  final String title;
  final String subtitle;
  final List<String> cells;
  final bool bold;
}

/// A name column that takes the room left, then narrow numeric columns.
class _Table extends StatelessWidget {
  const _Table({required this.header, required this.rows});

  final List<String> header;
  final List<_Row> rows;

  static const _widths = [36.0, 34.0, 30.0, 30.0, 42.0];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const numbers = TextStyle(fontSize: 15);
    Widget cells(List<String> values, TextStyle style) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < values.length; i++)
          SizedBox(
            width: _widths[i],
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  values[i],
                  maxLines: 1,
                  // Runs, then wickets, are what people look for first.
                  style: i == (header.first == 'Batter' ? 0 : 3)
                      ? style.copyWith(fontWeight: FontWeight.w700)
                      : style,
                ),
              ),
            ),
          ),
      ],
    );
    final headStyle = TextStyle(color: colors.muted, fontSize: 13);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(header.first, style: headStyle)),
            cells(header.sublist(1), headStyle),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Divider(),
        ),
        for (final r in rows)
          Padding(
            key: r.key,
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: r.bold
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      Text(
                        r.subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                cells(r.cells, numbers),
              ],
            ),
          ),
      ],
    );
  }
}
