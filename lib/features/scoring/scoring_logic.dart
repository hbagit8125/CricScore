import 'package:cricket_engine/cricket_engine.dart';

/// An extra armed on the keypad, waiting for the runs key.
enum ArmedExtra {
  none,
  wide,
  noBall,
  byes,
  legByes,

  /// No-ball where the runs were byes.
  noBallByes,

  /// No-ball where the runs were leg byes.
  noBallLegByes;

  DeliveryKind get deliveryKind => switch (this) {
    wide => DeliveryKind.wide,
    noBall || noBallByes || noBallLegByes => DeliveryKind.noBall,
    _ => DeliveryKind.legal,
  };

  RunsTo get runsTo => switch (this) {
    byes || noBallByes => RunsTo.byes,
    legByes || noBallLegByes => RunsTo.legByes,
    _ => RunsTo.batter,
  };

  /// Six can only come off the bat.
  bool get allowsSix => this == none || this == noBall;

  /// Zero byes is not a thing; a dot ball is recorded instead.
  bool get allowsZero => runsTo == RunsTo.batter;

  /// Tapping an extra key again disarms it; byes and leg byes combine with
  /// an armed no-ball.
  ArmedExtra toggle(ArmedExtra key) => switch ((this, key)) {
    (noBall, byes) => noBallByes,
    (noBall, legByes) => noBallLegByes,
    (noBallByes, byes) || (noBallLegByes, legByes) => noBall,
    _ when this == key => none,
    _ => key,
  };
}

/// The delivery for a runs key pressed with [extra] armed. A 4 counts as a
/// boundary; 0-3 and 5 as runs taken.
///
/// With [allRun] a 4 was run between the wickets, with no boundary.
Delivery deliveryFor(
  ArmedExtra extra,
  int runs, {
  Dismissal? dismissal,
  bool allRun = false,
}) {
  final boundary = (runs == 4 || runs == 6) && dismissal == null && !allRun
      ? runs
      : 0;
  return Delivery(
    kind: extra.deliveryKind,
    runsTo: extra.runsTo,
    completedRuns: boundary == 0 ? runs : 0,
    boundary: boundary,
    dismissal: dismissal,
  );
}

/// Short label for a ball in the over strip, e.g. `•`, `4`, `2wd`, `nb4`,
/// `1lb`, `W`.
String ballLabel(Delivery d, MatchRules rules) {
  final runs = d.runs;
  final String base;
  switch (d.kind) {
    case DeliveryKind.wide:
      final w = rules.wideRuns + runs;
      base = w == 1 ? 'wd' : '${w}wd';
    case DeliveryKind.noBall:
      final suffix = switch (d.runsTo) {
        RunsTo.batter => runs == 0 ? '' : '$runs',
        RunsTo.byes => '+${runs}b',
        RunsTo.legByes => '+${runs}lb',
      };
      base = 'nb$suffix';
    case DeliveryKind.legal:
      base = switch (d.runsTo) {
        RunsTo.batter => runs == 0 ? '•' : '$runs',
        RunsTo.byes => '${runs}b',
        RunsTo.legByes => '${runs}lb',
      };
  }
  if (d.dismissal == null) return base;
  if (base == '•') return 'W';
  return '$base W';
}

/// How far an innings has come, from 0 to 1: runs towards the target in a
/// chase, otherwise balls bowled. Without either, 0.
double inningsProgress(InningsState inn) {
  if (inn.target case final target? when target > 0) {
    return (inn.runs / target).clamp(0, 1);
  }
  if (inn.ballLimit case final limit? when limit > 0) {
    return (inn.legalBalls / limit).clamp(0, 1);
  }
  return 0;
}

/// A ball said aloud: "Four", "Wide, 2 runs", "Wicket, run out".
String ballInWords(Delivery d, MatchRules rules) {
  String count(int n, String one, String many) =>
      n == 1 ? '1 $one' : '$n $many';
  final off = d.runs;
  final runs = switch (d.runsTo) {
    RunsTo.batter =>
      d.boundary == 4
          ? 'four'
          : d.boundary == 6
          ? 'six'
          : count(off, 'run', 'runs'),
    RunsTo.byes => count(off, 'bye', 'byes'),
    RunsTo.legByes => count(off, 'leg bye', 'leg byes'),
  };
  final parts = [
    if (d.dismissal case final out?)
      'wicket, ${dismissalName(out.kind).toLowerCase()}',
    if (d.kind == DeliveryKind.wide) 'wide',
    if (d.kind == DeliveryKind.noBall) 'no-ball',
    if (off > 0)
      runs
    else if (d.kind == DeliveryKind.legal && d.dismissal == null)
      'dot ball',
  ];
  final said = parts.join(', ');
  return said[0].toUpperCase() + said.substring(1);
}

/// What Undo will take back: "Undo 4", "Undo wicket", "Undo wide".
String undoLabel(Match match) {
  for (final e in match.events.reversed) {
    switch (e) {
      // These go together with the action before them.
      case BatterIn() || BowlerSelected() || OpenersSelected():
        continue;
      case Delivery(dismissal: _?):
        return 'Undo wicket';
      case Delivery():
        final label = ballLabel(e, match.setup.rules);
        return label == '•' ? 'Undo dot ball' : 'Undo $label';
      default:
        return 'Undo last action';
    }
  }
  return 'Undo';
}

/// "Over 4, ball 3" for the ball about to be bowled.
String nextBallLabel(InningsState inn) {
  final over = inn.currentOver;
  final legal = over?.deliveries.where((d) => d.delivery.isLegal).length ?? 0;
  if (inn.ballsPerOver == 5) return 'Ball ${inn.legalBalls + 1}';
  final number = over?.number ?? inn.overs.length + 1;
  return 'Over $number, ball ${legal + 1}';
}

/// Plain names for dismissal kinds, as the scorer chooses them.
String dismissalName(DismissalKind k) => switch (k) {
  DismissalKind.bowled => 'Bowled',
  DismissalKind.caught => 'Caught',
  DismissalKind.lbw => 'LBW',
  DismissalKind.stumped => 'Stumped',
  DismissalKind.hitWicket => 'Hit wicket',
  DismissalKind.runOut => 'Run out',
  DismissalKind.obstructingTheField => 'Obstructing the field',
  DismissalKind.hitTheBallTwice => 'Hit the ball twice',
  DismissalKind.timedOut => 'Timed out',
  DismissalKind.retiredOut => 'Retired out',
};

/// "Caught Shah b Ali", "b Ali", "run out (Khan)", "not out"…
String howOut(BatterCard b, String Function(String) name) {
  final d = b.dismissal;
  if (d == null) {
    return switch (b.status) {
      BatterStatus.batting || BatterStatus.notOut => 'not out',
      BatterStatus.retiredNotOut => 'retired not out',
      BatterStatus.out => 'out',
    };
  }
  final bowler = d.bowlerId == null ? null : name(d.bowlerId!);
  final fielder = d.fielderId == null ? null : name(d.fielderId!);
  return switch (d.kind) {
    DismissalKind.bowled => 'b $bowler',
    DismissalKind.lbw => 'lbw b $bowler',
    DismissalKind.caught when fielder == null => 'c ? b $bowler',
    DismissalKind.caught when fielder == bowler => 'c & b $bowler',
    DismissalKind.caught => 'c $fielder b $bowler',
    DismissalKind.stumped => 'st ${fielder ?? '?'} b $bowler',
    DismissalKind.hitWicket => 'hit wicket b $bowler',
    DismissalKind.runOut => fielder == null ? 'run out' : 'run out ($fielder)',
    final k => dismissalName(k).toLowerCase(),
  };
}

/// Overs as scorers show them; The Hundred counts balls.
String oversLabel(InningsState inn) =>
    inn.ballsPerOver == 5 ? '${inn.legalBalls} balls' : '${inn.oversText} ov';

/// "Need 39 off 22 balls" while chasing; null otherwise.
String? chaseLine(InningsState inn) {
  final need = inn.runsRequired;
  if (need == null || inn.isClosed) return null;
  final left = inn.ballsRemaining;
  if (left == null) return 'Need $need to win';
  return 'Need $need off $left ${left == 1 ? 'ball' : 'balls'}';
}

/// Overs for a ball count as typed: "20", or "7.3" for a part over.
String oversText(int balls, int ballsPerOver) {
  final part = balls % ballsPerOver;
  final whole = balls ~/ ballsPerOver;
  return part == 0 ? '$whole' : '$whole.$part';
}

/// Legal balls for overs typed as "20" or "7.3"; null when not valid.
int? parseOvers(String text, int ballsPerOver) {
  final match = RegExp(r'^\s*(\d+)(?:\.(\d))?\s*$').firstMatch(text);
  if (match == null) return null;
  final whole = int.parse(match[1]!);
  final part = int.parse(match[2] ?? '0');
  if (part >= ballsPerOver) return null;
  final balls = whole * ballsPerOver + part;
  return balls == 0 ? null : balls;
}

/// "Over 4, delivery 3" for a recorded ball.
String ballPosition(Match match, DeliveryRecord ball) {
  for (final inn in match.state.innings) {
    for (final over in inn.overs) {
      final i = over.deliveries.indexWhere(
        (d) => d.eventIndex == ball.eventIndex,
      );
      if (i >= 0) return 'Over ${over.number}, delivery ${i + 1}';
    }
  }
  return 'Ball';
}

/// "566/8d", or "forfeited" for an innings given up before it started.
String inningsScore(InningsState inn) => switch (inn.endReason) {
  InningsEndReason.forfeited => 'forfeited',
  InningsEndReason.declared => '${inn.runs}/${inn.wickets}d',
  _ => '${inn.runs}/${inn.wickets}',
};

/// "Lead by 45", "Trail by 120" or "Scores level" for the side batting in
/// a two-innings match, once the other side has batted. Null in the first
/// innings and while chasing, where [chaseLine] applies instead.
String? leadLine(MatchState state) {
  final inn = state.currentInnings;
  if (inn == null || inn.kind != InningsKind.regular || inn.target != null) {
    return null;
  }
  if (!state.setup.rules.isTwoInnings || inn.number == 1) return null;
  var diff = 0;
  for (final i in state.innings) {
    if (i.kind != InningsKind.regular || i.number > inn.number) continue;
    diff += i.battingTeamId == inn.battingTeamId ? i.runs : -i.runs;
  }
  if (diff == 0) return 'Scores level';
  return diff > 0 ? 'Lead by $diff' : 'Trail by ${-diff}';
}

/// "Day 2 of 5" in a match played over days; null otherwise.
String? dayLabel(MatchState state) {
  final rules = state.setup.rules;
  if (!rules.isTwoInnings && rules.days == null) return null;
  final days = rules.days;
  return days == null ? 'Day ${state.day}' : 'Day ${state.day} of $days';
}

String stoppageName(StoppageKind k) => switch (k) {
  StoppageKind.drinks => 'Drinks',
  StoppageKind.lunch => 'Lunch',
  StoppageKind.tea => 'Tea',
  StoppageKind.stumps => 'Stumps',
  StoppageKind.weather => 'Rain or bad light',
  StoppageKind.other => 'Play stopped',
};

/// Who is playing for [teamId] now, in batting order, with substitutes in
/// the places of the players they replaced.
List<String> playingIds(MatchState state, String teamId) {
  final ids = [for (final p in state.setup.team(teamId).players) p.id];
  for (final s in state.substitutions) {
    final i = ids.indexOf(s.outPlayerId);
    if (i >= 0) ids[i] = s.inPlayerId;
  }
  return ids;
}

/// Named substitutes of [teamId] who have not come on yet.
List<String> unusedSubstitutes(MatchState state, String teamId) {
  final used = {for (final s in state.substitutions) s.inPlayerId};
  return [
    for (final p in state.setup.team(teamId).substitutes)
      if (!used.contains(p.id)) p.id,
  ];
}
