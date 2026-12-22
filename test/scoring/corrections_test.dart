import 'package:cric_score/features/home/home_screen.dart';
import 'package:cric_score/features/scorecard/scorecard_text.dart';
import 'package:cric_score/features/scoring/scoring_logic.dart';
import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/demo_match.dart';
import 'scoring_flow_test.dart' show current, innings, startMatch;

void main() {
  testWidgets('the wrong bowler is changed before the first ball', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    for (var i = 0; i < 6; i++) {
      await app.tapKey('runs1');
    }
    await app.tap(find.text('Suggested'));
    final wrong = innings(tester).bowlerId!;
    await app.tapKey('changeBowler');
    final right = current(
      tester,
    ).bowlerOptions().eligible.firstWhere((id) => id != wrong);
    await app.tapInList('bowler-$right');
    expect(innings(tester).bowlerId, right);
    expect(findScore('6/0'), findsOneWidget, reason: 'no ball is lost');
    await app.stop();
  });

  testWidgets('the wrong bowler is corrected after balls were bowled', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    final wrong = innings(tester).bowlerId!;
    await app.tapKey('runs4');
    await app.tapKey('runs1');
    await app.tapKey('changeBowler');
    await app.tapKey('bowlerWrong');
    final right = current(
      tester,
    ).setup.team(innings(tester).bowlingTeamId).players.first.id;
    await app.tapInList('bowler-$right');
    expect(innings(tester).bowler(wrong), isNull);
    expect(innings(tester).bowler(right)!.runs, 5);
    await app.stop();
  });

  testWidgets('a ball from an earlier over is corrected from the scorecard', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    for (var i = 0; i < 6; i++) {
      await app.tapKey('runs1');
    }
    await app.tap(find.text('Suggested'));
    await app.tapKey('runs0');
    final first = innings(tester).overs.first.deliveries.first;
    await app.tapKey('scorecard');
    await app.tapKey('ball-${first.eventIndex}');
    await app.tapKey('edit-runs4');
    expect(findScore('9/0'), findsWidgets);
    await app.stop();
  });

  testWidgets('an all-run four is not a boundary', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    await app.tapKey('more');
    await app.tapKey('more-fourRun');
    expect(findScore('4/0'), findsOneWidget);
    expect(innings(tester).batters.first.runs, 4);
    expect(innings(tester).batters.first.fours, 0);
    await app.stop();
  });

  testWidgets('a run out records the fielder and whether they crossed', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    final striker = innings(tester).strikerId!;
    final other = innings(tester).nonStrikerId!;
    final fielder = current(
      tester,
    ).setup.team(innings(tester).bowlingTeamId).players.first.id;
    await app.tapKey('wicket');
    await app.tapKey('out-runOut');
    await app.tapKey('outBatter-$striker');
    await app.tapKey('crossed');
    await app.tapKey('runOutBy-$fielder');
    await app.tapKey('completed-0');
    expect(innings(tester).batter(striker)!.dismissal!.fielderId, fielder);
    expect(innings(tester).strikerId, other, reason: 'they had crossed');
    await app.stop();
  });

  testWidgets('balls from another phone appear on an open match', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    await app.tapKey('runs1');
    final before = current(tester);
    // The other phone's version arrives in the cloud.
    final after = before.apply(const Delivery.six());
    final id = app.cloud.docs.keys
        .firstWhere((k) => k.split('/').length == 2)
        .split('/')
        .last;
    app
        .cloud
        .docs['matches/$id/events/${'${before.events.length}'.padLeft(6, '0')}'] = {
      'seq': before.events.length,
      'e': MatchJson.eventToJson(const Delivery.six()),
    };
    app.cloud.docs['matches/$id']!
      ..['eventCount'] = after.events.length
      ..['scorerDeviceId'] = 'other phone';
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await app.settle(rounds: 8);
    expect(findScore('7/0'), findsOneWidget);
    await app.tapKey('runs1');
    expect(findScore('8/0'), findsOneWidget);
    await app.stop();
  });

  group('setup', () {
    testWidgets('teams: new, saved, switched and benched', (tester) async {
      final app = AppHarness(tester);
      await app.start();
      Future<List<String>> names() async => (await tester.runAsync(
        () => app.db.select(app.db.teams).get(),
      ))!.map((t) => t.name).toList()..sort();

      await app.tap(find.text('New match'));
      await tester.enterText(find.byType(TextField).at(0), 'Lions');
      await tester.enterText(find.byType(TextField).at(1), 'Tigers');
      await app.tapKey('startMatch');
      expect(await names(), ['Lions', 'Tigers']);
      await tester.tapAt(const Offset(10, 10));
      await app.settle();
      await tester.pageBack();
      await app.settle();

      // A third team, leaving the first two as they were.
      await app.tap(find.text('New match'));
      await app.tap(find.text('Switch').first);
      await app.tapKey('pickTeam-new');
      await tester.enterText(find.byType(TextField).first, 'Hawks');
      await app.tap(find.text('Custom'));
      await app.tapKey('startMatch');
      expect(await names(), ['Hawks', 'Lions', 'Tigers']);
      final players = (await tester.runAsync(
        () => app.db.select(app.db.players).get(),
      ))!;
      final teams = (await tester.runAsync(
        () => app.db.select(app.db.teams).get(),
      ))!;
      int squad(String name) {
        final id = teams.firstWhere((t) => t.name == name).id;
        return players.where((p) => p.teamId == id).length;
      }

      expect(squad('Hawks'), 8);
      expect({squad('Lions'), squad('Tigers')}, {11}, reason: 'nobody lost');
      await app.stop();
    });

    testWidgets('house rules are used and remembered', (tester) async {
      final app = AppHarness(tester);
      await app.start();
      await app.tap(find.text('New match'));
      await app.tap(find.text('Custom'));
      await app.tapKey('houseRules');
      await app.tapKey('lastBatterAlone');
      await app.tapKey('startMatch');
      expect(current(tester).setup.rules.lastBatterCanBatAlone, isTrue);
      await tester.tapAt(const Offset(10, 10));
      await app.settle();
      await tester.pageBack();
      await app.settle();
      await app.tap(find.text('New match'));
      expect(find.textContaining('last batter can bat alone'), findsOneWidget);
      await app.stop();
    });
  });

  testWidgets('the scorecard is copied as text', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final app = AppHarness(tester);
    await app.start();
    await startMatch(app);
    await app.tapKey('runs4');
    await app.tapKey('scorecard');
    await app.tapKey('copyScorecard');
    expect(copied, startsWith('Team A v Team B\nT20\n'));
    expect(copied, contains('Team A: 4/0 (0.1 ov)'));
    await app.stop();
  });

  test('a finished match as text', () {
    final m = playDemo(demoSetup(), seed: 5);
    final text = scorecardText(m);
    expect(text, contains(m.state.result!.describe(m.setup)));
    expect(text, contains('Bowling'));
    expect(text, contains('Arjun Menon'));
  });

  test('balls are described in words', () {
    const rules = MatchRules.t20;
    expect(ballInWords(const Delivery.dot(), rules), 'Dot ball');
    expect(ballInWords(const Delivery.four(), rules), 'Four');
    expect(ballInWords(const Delivery.runs(1), rules), '1 run');
    expect(ballInWords(const Delivery.wide(runs: 2), rules), 'Wide, 2 runs');
    expect(
      ballInWords(
        const Delivery.wicket(
          Dismissal(kind: DismissalKind.bowled, batterId: 'x'),
        ),
        rules,
      ),
      'Wicket, bowled',
    );
  });

  test('days are named', () {
    final now = DateTime(2026, 12, 22, 9);
    expect(dayName(DateTime(2026, 12, 22, 1), now: now), 'today');
    expect(dayName(DateTime(2026, 12, 21, 23), now: now), 'yesterday');
    expect(dayName(DateTime(2026, 11, 3), now: now), '3 Nov');
    expect(dayName(DateTime(2025, 11, 3), now: now), '3 Nov 2025');
  });
}
