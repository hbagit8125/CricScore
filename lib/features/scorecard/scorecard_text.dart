import 'package:cricket_engine/cricket_engine.dart';

import '../scoring/scoring_logic.dart';
import '../scoring/widgets/score_panels.dart';
import 'scorecard_screen.dart';

/// The scorecard as plain text, for pasting into a chat.
String scorecardText(Match match) {
  final setup = match.setup;
  final nameOf = nameLookup(setup);
  final out = StringBuffer()
    ..writeln('${setup.teamA.name} v ${setup.teamB.name}')
    ..writeln(setup.rules.name);
  if (match.state.result case final result?) {
    out.writeln(result.describe(setup));
  }
  for (final inn in match.state.innings) {
    if (inn.batters.isEmpty && !inn.isClosed) continue;
    out
      ..writeln()
      ..writeln(
        '${inningsLabel(match, inn)}: ${inningsScore(inn)} '
        '(${oversLabel(inn)})',
      );
    for (final b in inn.batters) {
      out.writeln(
        '${nameOf(b.playerId)} ${b.runs} (${b.balls}), ${howOut(b, nameOf)}',
      );
    }
    if (inn.extras.total > 0) out.writeln('Extras ${inn.extras.total}');
    if (inn.bowlers.isNotEmpty) {
      out
        ..writeln()
        ..writeln('Bowling');
      for (final b in inn.bowlers) {
        out.writeln('${nameOf(b.playerId)} ${b.figures(inn.ballsPerOver)}');
      }
    }
    if (match.state.result == null) {
      if (chaseLine(inn) case final line?) out.writeln(line);
    }
  }
  return out.toString().trimRight();
}
