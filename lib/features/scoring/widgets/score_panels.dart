import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/scoreboard.dart';
import '../../../core/ui/ui.dart';
import '../scoring_logic.dart';

/// Looks up player names across both squads.
typedef NameOf = String Function(String playerId);

NameOf nameLookup(MatchSetup setup) {
  final names = {
    for (final p in [...setup.teamA.squad, ...setup.teamB.squad]) p.id: p.name,
  };
  return (id) => names[id] ?? '?';
}

/// The scoreboard: the side batting, the score on its plates, overs, and
/// the chase or run rate. [child] goes at the foot of the board.
class ScoreBoard extends StatelessWidget {
  const ScoreBoard({
    super.key,
    required this.innings,
    required this.setup,
    this.day,
    this.lead,
    this.child,
    this.compact = false,
  });

  final InningsState innings;
  final MatchSetup setup;

  /// "Day 2 of 5", for matches played over days.
  final String? day;

  /// "Lead by 45", in two-innings matches.
  final String? lead;
  final Widget? child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final inn = innings;
    final headline = [?chaseLine(inn), ?lead].join(', ');
    final rrr = inn.requiredRunRate;
    final small = TextStyle(color: colors.muted, fontSize: 14);
    return GlassPanel(
      child: Stack(
        children: [
          Positioned.fill(child: WaterLevel(level: inningsProgress(inn))),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              compact ? 8 : 14,
              16,
              compact ? 4 : 8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        setup.team(inn.battingTeamId).name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.foreground,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (inn.kind == InningsKind.superOver) ...[
                      const SizedBox(width: 8),
                      Tag(
                        'Super over',
                        fill: colors.accent,
                        ink: colors.onAccent,
                      ),
                    ],
                    if (inn.freeHitNext) ...[
                      const SizedBox(width: 8),
                      Tag(
                        'Free hit',
                        fill: colors.accent,
                        ink: colors.onAccent,
                      ),
                    ],
                    if (day != null) ...[
                      const SizedBox(width: 8),
                      Text(day!, key: const Key('day'), style: small),
                    ],
                  ],
                ),
                SizedBox(height: compact ? 6 : 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 3,
                      child: ScorePlates(
                        runs: inn.runs,
                        wickets: inn.wickets,
                        height: compact ? 52 : 74,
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
                              key: const Key('overs'),
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                fontWeight: FontWeight.w600,
                                fontSize: 23,
                                height: 1.15,
                                color: colors.foreground,
                              ),
                            ),
                            Text(
                              'Run rate ${inn.runRate.toStringAsFixed(2)}',
                              maxLines: 1,
                              style: small,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (headline.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      text: headline,
                      style: TextStyle(
                        color: colors.accent,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      children: [
                        if (rrr != null)
                          TextSpan(
                            text: compact
                                ? '   RRR ${rrr.toStringAsFixed(2)}'
                                : '   at ${rrr.toStringAsFixed(2)} an over',
                            style: small.copyWith(fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                    key: const Key('headline'),
                  ),
                ],
                ?child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The batters at the crease and the bowler, as rows of the scorebook.
class AtTheCrease extends StatelessWidget {
  const AtTheCrease({
    super.key,
    required this.innings,
    required this.nameOf,
    this.onChangeBowler,
    this.compact = false,
  });

  final InningsState innings;
  final NameOf nameOf;

  /// Null when the bowler cannot be changed now.
  final VoidCallback? onChangeBowler;

  /// Leaves out the headings, so everyone fits above the keypad on a small
  /// phone.
  final bool compact;

  static const _columns = [38.0, 34.0, 30.0, 30.0];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final inn = innings;
    final small = TextStyle(
      color: colors.muted,
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    Widget row(
      String name,
      List<String> cells, {
      bool strong = false,
      Widget? lead,
      TextStyle? style,
      Widget? after,
    }) => Row(
      children: [
        SizedBox(width: 22, child: lead),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      style ??
                      TextStyle(
                        fontSize: 16,
                        fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
              ?after,
            ],
          ),
        ),
        for (final (i, c) in cells.indexed)
          SizedBox(
            width: _columns[i],
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  c,
                  maxLines: 1,
                  style:
                      style ??
                      TextStyle(
                        fontSize: 16,
                        fontWeight: i == 0 || strong
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                ),
              ),
            ),
          ),
      ],
    );

    Widget batter(String id, {required bool striker}) {
      final b = inn.batter(id);
      return Semantics(
        label:
            '${nameOf(id)}${striker ? ', on strike' : ''}, '
            '${b?.runs ?? 0} off ${b?.balls ?? 0} balls',
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 2 : 5),
          child: row(
            nameOf(id),
            [
              '${b?.runs ?? 0}',
              '${b?.balls ?? 0}',
              '${b?.fours ?? 0}',
              '${b?.sixes ?? 0}',
            ],
            strong: striker,
            lead: striker
                ? Icon(Icons.sports_cricket, size: 17, color: colors.foreground)
                : null,
          ),
        ),
      );
    }

    final bowlerId = inn.bowlerId ?? inn.currentOver?.bowlerIds.last;
    final card = bowlerId == null ? null : inn.bowler(bowlerId);
    final p = inn.partnerships.isEmpty ? null : inn.partnerships.last;
    return GlassRows(
      padding: compact
          ? const EdgeInsets.fromLTRB(14, 4, 16, 0)
          : const EdgeInsets.fromLTRB(14, 12, 16, 8),
      children: [
        if (!compact)
          row(
            p == null ? 'Batting' : 'Partnership ${p.runs} off ${p.balls}',
            const ['R', 'B', '4s', '6s'],
            style: small,
          ),
        if (inn.strikerId case final id?) batter(id, striker: true),
        if (inn.nonStrikerId case final id?) batter(id, striker: false),
        Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 2 : 6),
          child: const Divider(),
        ),
        if (!compact) row('Bowling', const ['O', 'M', 'R', 'W'], style: small),
        if (bowlerId != null)
          row(
            nameOf(bowlerId),
            [
              card == null
                  ? '0.0'
                  : formatOvers(card.legalBalls, inn.ballsPerOver),
              '${card?.maidens ?? 0}',
              '${card?.runs ?? 0}',
              '${card?.wickets ?? 0}',
            ],
            after: onChangeBowler == null
                ? null
                : TextButton(
                    key: const Key('changeBowler'),
                    onPressed: onChangeBowler,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.extras,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    child: const Text('Change'),
                  ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(left: 22, top: 4, bottom: 4),
            child: Text(
              'Not chosen yet',
              style: TextStyle(color: colors.muted, fontSize: 16),
            ),
          ),
      ],
    );
  }
}

/// The balls of the over in progress, or of the last over between overs,
/// on the board. Tapping a ball opens it for correction.
class OverStrip extends StatelessWidget {
  const OverStrip({
    super.key,
    required this.innings,
    required this.rules,
    this.onBallTap,
  });

  final InningsState innings;
  final MatchRules rules;
  final ValueChanged<DeliveryRecord>? onBallTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final overs = innings.overs.where((o) => o.deliveries.isNotEmpty);
    final over = innings.currentOver ?? (overs.isEmpty ? null : overs.last);
    final balls = over?.deliveries ?? const <DeliveryRecord>[];
    final legal = balls.where((d) => d.delivery.isLegal).length;
    final empty = over == null || over.isComplete
        ? 0
        : (rules.ballsPerOver - legal).clamp(0, rules.ballsPerOver);
    final title = over != null && over.isComplete
        ? 'Over ${over.number}'
        : 'This over';
    final marks = [
      for (final d in balls)
        BallMark(
          key: Key('ball-${d.eventIndex}'),
          record: d,
          rules: rules,
          onTap: onBallTap == null ? null : () => onBallTap!(d),
        ),
      for (var i = 0; i < empty; i++) BallMark(rules: rules),
    ];
    // Always one line, so a long over does not push the batters off a small
    // phone; it scrolls, showing the latest balls first.
    final strip = Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: marks),
      ),
    );
    return LayoutBuilder(
      // A long over, or a small phone, needs the whole width for its balls.
      builder: (context, box) =>
          box.maxWidth < 74 + marks.length * BallMark.touch
          ? Semantics(label: title, child: strip)
          : Row(
              children: [
                SizedBox(
                  width: 74,
                  child: Text(
                    title,
                    style: TextStyle(color: colors.muted, fontSize: 14),
                  ),
                ),
                Expanded(child: strip),
              ],
            ),
    );
  }
}

/// One ball as a scorer writes it in the book: a dot, a number, or letters
/// for extras, each in a small bubble. Boundaries, wickets and extras are
/// filled in their colour.
/// Without a record, an empty space still to be bowled.
class BallMark extends StatelessWidget {
  const BallMark({super.key, this.record, required this.rules, this.onTap});

  final DeliveryRecord? record;
  final MatchRules rules;
  final VoidCallback? onTap;

  /// Room for a finger around each mark.
  static const touch = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final d = record?.delivery;
    const size = 30.0;
    if (d == null) {
      return ExcludeSemantics(
        child: SizedBox.square(
          dimension: touch,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.line, width: 1.5),
              ),
            ),
          ),
        ),
      );
    }
    final boundary = d.boundary != 0 && d.runsTo == RunsTo.batter;
    final extra = d.kind != DeliveryKind.legal || d.runsTo != RunsTo.batter;
    final Color? fill = d.dismissal != null
        ? colors.wicket
        : boundary && d.kind == DeliveryKind.legal
        ? colors.runs
        : extra
        ? colors.extras
        : null;
    final ink = fill == null ? colors.foreground : colors.onSemantic;
    final label = ballLabel(d, rules);
    final mark = CustomPaint(
      painter: BubblePainter(
        color: fill ?? colors.key,
        colors: colors,
        tinted: fill != null,
        shadow: false,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: size,
          minHeight: size,
          maxHeight: size,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          // widthFactor keeps the mark as narrow as its label.
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.2),
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
    final padded = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: touch, minHeight: touch),
      child: Center(widthFactor: 1, heightFactor: 1, child: mark),
    );
    return Semantics(
      button: onTap != null,
      label: ballInWords(d, rules),
      hint: onTap == null ? null : 'Correct this ball',
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null
          ? padded
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: padded,
            ),
    );
  }
}
