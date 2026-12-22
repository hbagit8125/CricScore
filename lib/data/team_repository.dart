import 'package:cricket_engine/cricket_engine.dart';
import 'package:drift/drift.dart';

import 'local/app_database.dart';

/// Saved teams and players, reused when setting up matches.
class TeamRepository {
  TeamRepository(this._db, {this.ownerUid, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;

  /// The signed-in account. Lists show only its teams; null shows all.
  final String? ownerUid;
  final DateTime Function() _clock;

  /// Saves [team] and its players in batting order, replacing any earlier
  /// version with the same id. Players saved before who are not in [team]
  /// stay in the squad, after the others, so a small-sided match never
  /// loses anyone.
  Future<void> save(TeamSheet team) {
    return _db.transaction(() async {
      await _db
          .into(_db.teams)
          .insertOnConflictUpdate(
            TeamsCompanion.insert(
              id: team.id,
              name: team.name,
              updatedAt: _clock(),
              ownerUid: Value(ownerUid),
              needsUpload: const Value(true),
            ),
          );
      final before =
          await (_db.select(_db.players)
                ..where((p) => p.teamId.equals(team.id))
                ..orderBy([(p) => OrderingTerm.asc(p.position)]))
              .get();
      final playing = {for (final p in team.squad) p.id};
      final squad = [
        for (final p in team.squad) (id: p.id, name: p.name),
        for (final p in before)
          if (!playing.contains(p.id)) (id: p.id, name: p.name),
      ];
      await (_db.delete(
        _db.players,
      )..where((p) => p.teamId.equals(team.id))).go();
      await _db.batch((b) {
        b.insertAll(_db.players, [
          for (final (i, p) in squad.indexed)
            PlayersCompanion.insert(
              id: p.id,
              teamId: team.id,
              name: p.name,
              position: i,
            ),
        ]);
      });
    });
  }

  /// Corrects a saved player's name, for the next match they play in.
  Future<void> renamePlayer(String playerId, String name) =>
      _db.transaction(() async {
        final player = await (_db.select(
          _db.players,
        )..where((p) => p.id.equals(playerId))).getSingleOrNull();
        if (player == null) return;
        await (_db.update(_db.players)..where((p) => p.id.equals(playerId)))
            .write(PlayersCompanion(name: Value(name)));
        await (_db.update(_db.teams)..where((t) => t.id.equals(player.teamId)))
            .write(const TeamsCompanion(needsUpload: Value(true)));
      });

  /// Most recently used first. Players come back in batting order as one
  /// list; the caller decides who plays.
  Stream<List<({String id, String name, List<PlayerRef> players})>> watchAll() {
    final uid = ownerUid;
    final query = _db.select(_db.teams)
      ..where(
        (t) => uid == null ? const Constant(true) : t.ownerUid.equals(uid),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().asyncMap((teams) async {
      final players = await (_db.select(
        _db.players,
      )..orderBy([(p) => OrderingTerm.asc(p.position)])).get();
      return [
        for (final t in teams)
          (
            id: t.id,
            name: t.name,
            players: [
              for (final p in players)
                if (p.teamId == t.id) PlayerRef(id: p.id, name: p.name),
            ],
          ),
      ];
    });
  }

  Future<void> delete(String id) =>
      (_db.delete(_db.teams)..where((t) => t.id.equals(id))).go();
}
