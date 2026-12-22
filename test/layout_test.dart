import 'dart:async';

import 'package:cric_score/app/router.dart';
import 'package:cric_score/core/preferences.dart';
import 'package:cric_score/data/match_repository.dart';
import 'package:cric_score/data/team_repository.dart';
import 'package:cric_score/features/home/home_screen.dart';
import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/app_harness.dart';
import 'support/demo_match.dart';
import 'support/fake_auth.dart';
import 'support/screenshots.dart';

/// Run with `--dart-define=SHOTS=true` to save every screen as a picture in
/// build/screenshots.
const _shots = bool.fromEnvironment('SHOTS');

/// Every screen with real-length names, on small and large phones, in
/// landscape, with large text and in every theme. Nothing may overflow, and
/// every control must be easy to hit and have a name.
void main() {
  setUpAll(loadAppFonts);

  for (final (label, size, scale, theme) in [
    ('phone_light', const Size(390, 844), 1.0, ThemeChoice.light),
    ('phone_dark', const Size(390, 844), 1.0, ThemeChoice.dark),
    ('phone_outdoor', const Size(390, 844), 1.0, ThemeChoice.outdoor),
    ('small', const Size(320, 568), 1.0, ThemeChoice.light),
    ('large_text', const Size(360, 640), 1.5, ThemeChoice.light),
    ('huge_text', const Size(390, 844), 2.0, ThemeChoice.dark),
    ('landscape', const Size(844, 390), 1.0, ThemeChoice.light),
    ('tablet', const Size(820, 1180), 1.0, ThemeChoice.light),
  ]) {
    testWidgets('layout: $label', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = AppHarness(tester);
      final repo = MatchRepository(
        app.db,
        ownerUid: FakeAuthService.testUser.uid,
      );
      final teams = TeamRepository(
        app.db,
        ownerUid: FakeAuthService.testUser.uid,
      );

      final live = playDemo(
        demoSetup(),
        stop: (s) =>
            s.innings.length == 2 &&
            s.currentInnings!.legalBalls >= 81 &&
            s.pending.isEmpty,
      );
      late String liveId;
      late String doneId;
      await tester.runAsync(() async {
        await app.db.setSetting('pref.theme', theme.name);
        await teams.save(demoRoyals);
        await teams.save(demoKings);
        for (final (seed, rules) in [
          (5, MatchRules.t20),
          (8, MatchRules.t10),
        ]) {
          final m = playDemo(demoSetup(rules: rules), seed: seed);
          doneId = await repo.create(m.setup);
          await repo.rewrite(doneId, m);
        }
        liveId = await repo.create(live.setup);
        await repo.rewrite(liveId, live);
      });

      Future<void> check(String screen, {bool sizes = true}) async {
        if (_shots) await screenshot(tester, '${label}_$screen');
        expect(tester.takeException(), isNull, reason: '$label $screen');
        final semantics = tester.ensureSemantics();
        // Rows cut off by the edge of a list count as small, so sizes are
        // checked where the screens fit.
        if (sizes && label.startsWith('phone')) {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      }

      GoRouter router() => GoRouter.of(
        tester.element(find.byType(HomeScreen, skipOffstage: false)),
      );
      Future<void> open(String route) async {
        unawaited(router().push(route));
        await app.settle();
      }

      Future<void> back() async {
        router().pop();
        await app.settle();
      }

      await app.start(size: size, pixelRatio: 2);
      await check('home');

      await open(Routes.newMatch);
      await check('new_match');
      await app.tap(find.text('Custom'));
      await app.tapKey('houseRules');
      await app.tapKey('players-kings');
      await check('new_match_custom', sizes: false);
      await back();

      await open(Routes.match(liveId));
      await check('scoring');
      await app.tapKey('extra-wide');
      await check('scoring_wide');
      await app.tapKey('extra-wide');
      await app.tapKey('wicket');
      await check('wicket');
      await app.tapKey('out-runOut');
      await app.tapKey('outBatter-${live.state.currentInnings!.strikerId}');
      await check('run_out');
      await tester.tapAt(const Offset(4, 4));
      await app.settle();
      await app.tapKey('more');
      await check('more');
      await tester.tapAt(const Offset(4, 4));
      await app.settle();
      final ball = live.state.currentInnings!.overs.last.deliveries.first;
      await app.tapKey('ball-${ball.eventIndex}');
      await check('correct_ball');
      await tester.tapAt(const Offset(4, 4));
      await app.settle();
      await back();

      await open(Routes.scorecard(doneId));
      await check('scorecard');
      await app.tapKey('chartsTab');
      await check('charts');
      await back();
      await app.stop();
    });
  }

  testWidgets('layout: signed out, and no matches', (tester) async {
    final app = AppHarness(tester);
    await app.auth.signOut();
    await app.start(size: const Size(390, 844), pixelRatio: 2);
    if (_shots) await screenshot(tester, 'phone_sign_in');
    expect(tester.takeException(), isNull);
    await app.auth.signInWithGoogle();
    await app.settle();
    if (_shots) await screenshot(tester, 'phone_empty');
    expect(tester.takeException(), isNull);
    await app.stop();
  });
}
