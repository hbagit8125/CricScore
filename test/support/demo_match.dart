import 'dart:math';

import 'package:cricket_engine/cricket_engine.dart';

/// Made-up sides with realistic names, for screenshots and layout tests.
TeamSheet demoTeam(String id, String name, List<String> players) => TeamSheet(
  id: id,
  name: name,
  players: [
    for (final (i, p) in players.indexed)
      PlayerRef(id: '$id-${i + 1}', name: p),
  ],
);

final demoKings = demoTeam('kings', 'Kovalam Kings', const [
  'Arjun Menon',
  'Faizal Rahman',
  'Nikhil Varma',
  'Rohit Pillai',
  'Sandeep Nair',
  'Vishnu Prasad',
  'Ajmal Basheer',
  'Jithin Thomas',
  'Kiran Das',
  'Manu Mathew',
  'Shyam Kurup',
]);

final demoRoyals = demoTeam('royals', 'Technopark Royals', const [
  'Aditya Rao',
  'Bilal Ahmed',
  'Deepak Suresh',
  'Gokul Krishnan',
  'Harish Iyer',
  'Imran Sheikh',
  'Joel George',
  'Lijo Varghese',
  'Pranav Shenoy',
  'Rahul Dev',
  'Tarun Bose',
]);

MatchSetup demoSetup({
  MatchRules rules = MatchRules.t20,
  TeamSheet? a,
  TeamSheet? b,
}) => MatchSetup(
  rules: rules,
  teamA: a ?? demoKings,
  teamB: b ?? demoRoyals,
  toss: const Toss(wonByTeamId: 'kings', decision: TossDecision.bat),
);

/// Plays [setup] ball by ball with a fixed seed until [stop] is true or the
/// match ends, answering every question with the engine's suggestion.
Match playDemo(
  MatchSetup setup, {
  int seed = 11,
  bool Function(MatchState state)? stop,
}) {
  final random = Random(seed);
  var m = Match.start(setup);
  while (!m.state.isComplete && !(stop?.call(m.state) ?? false)) {
    final state = m.state;
    if (state.pending.isNotEmpty) {
      m = switch (state.pending.first) {
        final ChooseOpeners q => m.apply(
          OpenersSelected(
            strikerId: q.suggestedStriker,
            nonStrikerId: q.suggestedNonStriker,
          ),
        ),
        final ChooseBatter q => m.apply(BatterIn(q.suggested)),
        final ChooseBowler q => m.apply(
          BowlerSelected(
            q.suggested ?? q.ineligible.keys.first,
            umpireAllowed: q.suggested == null,
          ),
        ),
        ChooseFollowOn() => m.apply(const FollowOn(enforce: true)),
      };
      continue;
    }
    final inn = state.currentInnings!;
    final x = random.nextInt(100);
    final Delivery ball;
    if (x < 4) {
      ball = const Delivery.wide();
    } else if (x < 6) {
      ball = const Delivery.noBall(runs: 1);
    } else if (x < 8) {
      ball = const Delivery.legByes(1);
    } else if (x < 13 && !inn.freeHitNext) {
      final fielders = setup.team(inn.bowlingTeamId).players;
      ball = Delivery.wicket(
        x < 11
            ? Dismissal(
                kind: DismissalKind.caught,
                batterId: inn.strikerId!,
                fielderId: fielders[random.nextInt(fielders.length)].id,
              )
            : Dismissal(kind: DismissalKind.bowled, batterId: inn.strikerId!),
      );
    } else {
      ball = switch (random.nextInt(20)) {
        < 7 => const Delivery.dot(),
        < 13 => const Delivery.runs(1),
        < 15 => const Delivery.runs(2),
        < 18 => const Delivery.four(),
        _ => const Delivery.six(),
      };
    }
    m = m.apply(ball);
  }
  return m;
}
