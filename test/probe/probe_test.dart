import 'dart:async';

import 'package:cric_score/app/router.dart';
import 'package:cric_score/core/preferences.dart';
import 'package:cric_score/data/match_repository.dart';
import 'package:cric_score/data/local/app_database.dart';
import 'package:cric_score/data/providers.dart';
import 'package:drift/native.dart';
import 'package:cric_score/data/team_repository.dart';
import 'package:cric_score/features/home/home_screen.dart';
import 'package:cric_score/features/scoring/scoring_screen.dart';
import 'package:cric_score/sync/cloud_store.dart';
import 'package:cric_score/sync/sync_service.dart';
import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/app_harness.dart';
import '../support/demo_match.dart';
import '../support/fake_auth.dart';
import '../support/memory_cloud_store.dart';
import '../support/screenshots.dart';

const uid = 'u1';

Future<String> seed(AppHarness app, Match m) async {
  final repo = MatchRepository(app.db, ownerUid: uid);
  String? id;
  unawaited(() async {
    final x = await repo.create(m.setup);
    if (m.events.isNotEmpty) await repo.rewrite(x, m);
    id = x;
  }());
  for (var i = 0; i < 100 && id == null; i++) {
    await app.settle(rounds: 1);
  }
  return id!;
}

Match current(WidgetTester t) {
  final s = t.widget<ScoringScreen>(find.byType(ScoringScreen));
  return ProviderScope.containerOf(t.element(find.byType(ScoringScreen)))
      .read(matchControllerProvider(s.matchId)).value!;
}

void open(AppHarness app, String route) => unawaited(
  GoRouter.of(app.tester.element(find.byType(HomeScreen, skipOffstage: false))).push(route));

bool mid(MatchState s) => s.innings.length == 2 && s.currentInnings!.legalBalls >= 81 && s.pending.isEmpty;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('PROBE saved squad survives a small-sided match', (t) async {
    final app = AppHarness(t);
    await t.runAsync(() async {
      await TeamRepository(app.db, ownerUid: uid).save(demoRoyals);
      await TeamRepository(app.db, ownerUid: uid).save(demoKings);
    });
    await app.start();
    await app.tap(find.text('New match'));
    await app.tap(find.text('Custom'));
    await app.tapKey('startMatch');
    final teams = await t.runAsync(() => _teams(app));
    debugPrint('RESULT squads after 8-a-side: ${[for (final x in teams!) '${x.name}:${x.players.length}']}');
    await app.stop();
  });

  testWidgets('PROBE typing a new team name keeps the old team', (t) async {
    final app = AppHarness(t);
    await t.runAsync(() async {
      await TeamRepository(app.db, ownerUid: uid).save(demoRoyals);
      await TeamRepository(app.db, ownerUid: uid).save(demoKings);
    });
    await app.start();
    await app.tap(find.text('New match'));
    await t.enterText(find.byType(TextField).first, 'Brand New XI');
    await app.tapKey('startMatch');
    final teams = await t.runAsync(() => _teams(app));
    debugPrint('RESULT teams after typing a new name: ${[for (final x in teams!) x.name]}');
    await app.stop();
  });

  testWidgets('PROBE wrong bowler before the first ball', (t) async {
    final app = AppHarness(t);
    await app.start();
    await app.tap(find.text('New match'));
    await app.tapKey('startMatch');
    await app.tapKey('startInnings');
    await app.tap(find.text('Suggested'));
    for (var i = 0; i < 6; i++) { await app.tapKey('runs1'); }
    await app.tap(find.text('Suggested'));
    await app.tapKey('more');
    await t.scrollUntilVisible(find.byKey(const Key('more-changeBowler')), 150, scrollable: find.byType(Scrollable).last);
    debugPrint('RESULT change bowler enabled before first ball: ${t.widget<ListTile>(find.byKey(const Key('more-changeBowler'))).enabled}');
    await t.tapAt(const Offset(200, 20)); await app.settle();
    await app.tapKey('undo');
    debugPrint('RESULT score after undoing only the bowler choice (was 6/0): ${current(t).state.currentInnings!.runs}');
    await app.stop();
  });

  testWidgets('PROBE rename reaches the saved team', (t) async {
    final app = AppHarness(t);
    await t.runAsync(() async {
      await TeamRepository(app.db, ownerUid: uid).save(demoRoyals);
      await TeamRepository(app.db, ownerUid: uid).save(demoKings);
    });
    await app.start();
    await app.tap(find.text('New match'));
    await app.tapKey('startMatch');
    await app.tapKey('startInnings');
    await app.tap(find.text('Suggested'));
    await app.tapKey('more');
    await app.tapInList('more-renamePlayer');
    await app.tapInList('rename-kings-1');
    await t.enterText(find.byKey(const Key('newName')), 'Arjun Menen');
    await app.tapKey('saveName');
    final teams = await t.runAsync(() => _teams(app));
    debugPrint('RESULT saved name after rename: ${teams!.firstWhere((x) => x.id == 'kings').players.first}');
    await app.stop();
  });

  testWidgets('PROBE scored on another phone while open here', (t) async {
    final app = AppHarness(t);
    await app.start();
    var m = playDemo(demoSetup(), stop: (s) => s.currentInnings!.legalBalls >= 8 && s.pending.isEmpty);
    final id = await seed(app, m);
    await app.settle();
    open(app, Routes.match(id));
    await app.settle();
    final more = m.apply(const Delivery.four()).apply(const Delivery.dot());
    unawaited(MatchRepository(app.db, ownerUid: uid).rewrite(id, more));
    await app.settle();
    debugPrint('RESULT screen shows ${current(t).state.currentInnings!.runs}, stored ${more.state.currentInnings!.runs}');
    await t.tap(find.byKey(const Key('runs1')));
    await app.settle();
    debugPrint('RESULT tap after remote change threw: ${t.takeException()?.toString().split('\n').first}; events now ${current(t).events.length} vs stored ${more.events.length}');
    await app.stop();
  });

  test('PROBE sync', () async {
    final appDb = AppDatabase(NativeDatabase.memory());
    {
      final repo = MatchRepository(appDb, ownerUid: uid);
      final cloud = MemoryCloudStore();
      final sync = SyncService(db: appDb, cloud: cloud, uid: uid, deviceId: 'phoneA');
      var m = playDemo(demoSetup(), stop: (s) => s.currentInnings!.legalBalls >= 8 && s.pending.isEmpty);
      final id = await repo.create(m.setup);
      await repo.rewrite(id, m);
      // align so both writes fall in one second
      while (DateTime.now().millisecond > 200) { await Future<void>.delayed(const Duration(milliseconds: 5)); }
      final m1 = m.apply(const Delivery.runs(1));
      await repo.append(id, m, m1);
      final m2 = m1.apply(const Delivery.six());
      Future<void>? during;
      cloud.onCommit = (_) => during ??= repo.append(id, m1, m2);
      final service = SyncService(db: appDb, cloud: _Slow(cloud), uid: uid, deviceId: 'phoneA');
      await service.pushMatch(id);
      await during;
      cloud.onCommit = null;
      await sync.pushPending();
      debugPrint('RESULT ball scored during an upload: phone has ${m2.events.length}, cloud has ${cloud.docs['matches/$id']!['eventCount']}');
      // two phones diverge
      await repo.rewrite(id, m2); await sync.pushPending();
      final otherDb = AppDatabase(NativeDatabase.memory()); 
      final syncB = SyncService(db: otherDb, cloud: cloud, uid: uid, deviceId: 'phoneB');
      await syncB.syncAll();
      final repoB = MatchRepository(otherDb, ownerUid: uid);
      final b = await repoB.load(id);
      final b2 = b.undo().undo().apply(const Delivery.four()).apply(const Delivery.runs(2)).apply(const Delivery.dot());
      await repoB.rewrite(id, b2); await syncB.syncAll();
      final a3 = m2.apply(const Delivery.dot());
      await repo.append(id, m2, a3);
      await sync.syncAll();
      final n = cloud.docs['matches/$id']!['eventCount']! as int;
      final log = [for (var i = 0; i < n; i++) MatchJson.eventFromJson((cloud.docs['matches/$id/events/${SyncService.seqId(i)}']!['e'] as Map).cast())];
      bool same(List<MatchEvent> x) => x.length == log.length && [for (var i = 0; i < x.length; i++) x[i] == log[i]].every((v) => v);
      debugPrint('RESULT two phones: cloud matches A ${same(a3.events)}, matches B ${same(b2.events)} (neither = corrupted mix)');
      // reads on resume
      final cloud2 = _Counting(cloud);
      final syncB2 = SyncService(db: otherDb, cloud: cloud2, uid: uid, deviceId: 'phoneB');
      await syncB2.syncAll(); final first = cloud2.reads; cloud2.reads = 0; await syncB2.syncAll();
      debugPrint('RESULT documents read when nothing changed (1 match): $first then ${cloud2.reads}');
      await otherDb.close();
    }
    await appDb.close();
  });

  testWidgets('PROBE 4-a-side bowlers', (t) async {
    final m = playDemo(demoSetup(rules: MatchRules.custom(overs: 8, playersPerSide: 4),
      a: demoTeam('kings', 'Kings', ['A', 'B', 'C', 'D']), b: demoTeam('royals', 'Royals', ['E', 'F', 'G', 'H'])),
      stop: (s) => s.pending.any((q) => q is ChooseBowler && q.eligible.isEmpty));
    debugPrint('RESULT 4-a-side, 8 overs: nobody may bowl after ${m.state.currentInnings!.oversText} overs');
    final app = AppHarness(t);
    await app.start(size: const Size(390, 844));
    final id = await seed(app, m);
    await app.settle();
    open(app, Routes.match(id));
    await app.settle();
    await screenshot(t, 'old_bug_nobody_can_bowl');
    await app.stop();
  });

  for (final (label, size, scale) in [
    ('390x844', const Size(390, 844), 1.0),
    ('320x568', const Size(320, 568), 1.0),
    ('360x640 large text 1.5', const Size(360, 640), 1.5),
    ('landscape 844x390', const Size(844, 390), 1.0),
    ('390x844 text 2.0', const Size(390, 844), 2.0),
  ]) {
    testWidgets('PROBE layout $label', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final tag = label.replaceAll(RegExp('[^a-z0-9.]'), '_');
      final app = AppHarness(t);
      final done = playDemo(demoSetup(), seed: 5);
      final live = playDemo(demoSetup(), stop: mid);
      final doneId = await seed(app, done);
      final liveId = await seed(app, live);
      Future<void> check(String screen) async {
        final e = t.takeException();
        debugPrint('RESULT layout $label $screen: ${e == null ? 'ok' : e.toString().split('\n').take(1).join()}');
        await screenshot(t, 'old_${tag}_$screen');
        t.takeException();
      }
      await app.start(size: size);
      await check('home');
      open(app, Routes.newMatch); await app.settle(); await check('new');
      GoRouter.of(t.element(find.byType(HomeScreen, skipOffstage: false))).pop(); await app.settle();
      open(app, Routes.match(liveId)); await app.settle(); await check('scoring');
      if (scale == 1.0) {
        final box = find.byKey(const Key('score-dummy'));
        expect(box, findsNothing);
        await t.tap(find.byKey(const Key('wicket'))); await app.settle(); await check('wicket');
        await t.tapAt(const Offset(5, 5)); await app.settle();
      }
      GoRouter.of(t.element(find.byType(HomeScreen, skipOffstage: false))).pop(); await app.settle();
      open(app, Routes.scorecard(doneId)); await app.settle(); await check('scorecard');
      if (scale == 1.0) { await t.tap(find.byKey(const Key('chartsTab'))); await app.settle(); await check('charts'); }
      await app.stop();
    });
  }

  testWidgets('PROBE signin + themes', (t) async {
    final app = AppHarness(t);
    await app.auth.signOut();
    await app.start(size: const Size(390, 844));
    await screenshot(t, 'old_signin');
    await app.auth.signInWithGoogle(); await app.settle();
    final id = await seed(app, playDemo(demoSetup(), stop: mid)); await app.settle();
    final c = ProviderScope.containerOf(t.element(find.byType(HomeScreen)));
    for (final th in [ThemeChoice.dark, ThemeChoice.outdoor]) {
      unawaited(c.read(preferencesProvider.notifier).setTheme(th)); await app.settle();
      open(app, Routes.match(id)); await app.settle();
      await screenshot(t, 'old_${th.name}_scoring');
      final h = t.ensureSemantics();
      for (final (n, g) in [('48dp taps', androidTapTargetGuideline), ('labels', labeledTapTargetGuideline), ('contrast', textContrastGuideline)]) {
        final r = await g.evaluate(t);
        debugPrint('RESULT a11y ${th.name} $n: ${r.passed ? 'pass' : r.reason!.split('\n').where((l) => l.contains('expected') || l.contains('label')).length} ${r.passed ? '' : r.reason!.replaceAll('\n', ' ').substring(0, 500.clamp(0, r.reason!.length))}');
      }
      h.dispose();
      GoRouter.of(t.element(find.byType(HomeScreen, skipOffstage: false))).pop(); await app.settle();
      await screenshot(t, 'old_${th.name}_home');
    }
    await app.stop();
  });
  FakeAuthService();
}

Future<List<({String id, String name, List<String> players})>> _teams(AppHarness app) async {
  final teams = await app.db.select(app.db.teams).get();
  final players = await app.db.select(app.db.players).get();
  return [for (final t in teams) (id: t.id, name: t.name, players: [for (final p in players..sort((a, b) => a.position - b.position)) if (p.teamId == t.id) p.name])];
}

class _Slow implements CloudStore {
  _Slow(this.c); final MemoryCloudStore c;
  @override Future<Map<String, Object?>?> get(String p) => c.get(p);
  @override Future<List<CloudDoc>> query(String col, {String? whereField, Object? isEqualTo, String? orderBy, int? limit}) => c.query(col, whereField: whereField, isEqualTo: isEqualTo, orderBy: orderBy, limit: limit);
  @override Future<void> commit(List<CloudWrite> w) async { await c.commit(w); await Future<void>.delayed(const Duration(milliseconds: 60)); }
}
class _Counting implements CloudStore {
  _Counting(this.c); final MemoryCloudStore c; int reads = 0;
  @override Future<Map<String, Object?>?> get(String p) { reads++; return c.get(p); }
  @override Future<List<CloudDoc>> query(String col, {String? whereField, Object? isEqualTo, String? orderBy, int? limit}) async { final r = await c.query(col, whereField: whereField, isEqualTo: isEqualTo, orderBy: orderBy, limit: limit); reads += r.length; return r; }
  @override Future<void> commit(List<CloudWrite> w) => c.commit(w);
}
