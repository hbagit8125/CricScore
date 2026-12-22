import 'dart:convert';

import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/ui.dart';
import '../../data/providers.dart';

typedef _Saved = ({String id, String name, List<PlayerRef> players});
typedef _Slot = ({String id, TextEditingController name});

const _uuid = Uuid();
const _lastRulesKey = 'lastRules';

/// The rules of the last match started on this device, or null.
final _lastRulesProvider = FutureProvider.autoDispose<MatchRules?>((ref) async {
  final raw = await ref.watch(databaseProvider).setting(_lastRulesKey);
  if (raw == null) return null;
  try {
    return MatchJson.rulesFromJson(
      (jsonDecode(raw) as Map).cast<String, Object?>(),
    );
  } on Object {
    return null; // From an older version; start with T20 instead.
  }
});

/// A team being set up: its saved id (if reused) and editable names.
class _TeamDraft {
  _TeamDraft.blank(String name)
    : id = _uuid.v4(),
      saved = false,
      name = TextEditingController(text: name),
      players = [];

  _TeamDraft.from(_Saved team)
    : id = team.id,
      // "Team A" was never really named, so typing a name gives it one.
      saved = !_placeholderTeam.hasMatch(team.name),
      name = TextEditingController(text: team.name),
      players = [
        for (final p in team.players)
          (
            id: p.id,
            name: TextEditingController(
              text: _placeholderPlayer.hasMatch(p.name) ? '' : p.name,
            ),
          ),
      ];

  static final _placeholderTeam = RegExp(r'^Team [AB]$');
  static final _placeholderPlayer = RegExp(r'^Player \d+$');

  final String id;

  /// A named team from an earlier match.
  final bool saved;
  final TextEditingController name;

  /// The squad in batting order: the side playing first, then the bench.
  /// Saved ids are kept so the same people keep their stats.
  final List<_Slot> players;

  void fill(int count) {
    while (players.length < count) {
      players.add((id: _uuid.v4(), name: TextEditingController()));
    }
  }

  void dispose() {
    name.dispose();
    for (final p in players) {
      p.name.dispose();
    }
  }
}

/// Everything before the first ball: format, teams and toss. Prefilled from
/// the last match, so starting can be a single tap.
class NewMatchScreen extends ConsumerStatefulWidget {
  const NewMatchScreen({super.key});

  @override
  ConsumerState<NewMatchScreen> createState() => _NewMatchScreenState();
}

class _NewMatchScreenState extends ConsumerState<NewMatchScreen> {
  static const _formats = [
    MatchRules.t20,
    MatchRules.odi,
    MatchRules.t10,
    MatchRules.hundred,
    MatchRules.test,
    MatchRules.firstClass,
  ];

  MatchRules? _preset = MatchRules.t20; // null = custom
  int _customOvers = 8;
  int _customPlayers = 8;

  /// Custom matches: one innings each with an overs limit, or two innings
  /// each over a number of days.
  var _customTwoInnings = false;
  int _customDays = 2;

  // House rules, for custom matches.
  int? _oversPerBowler; // null = the usual share, 0 = any number
  var _freeHit = false;
  var _superOver = false;
  var _lastBatterAlone = false;
  var _lbw = true;
  int _retireAt = 0; // 0 = never
  int _wideRuns = 1;
  int _noBallRuns = 1;

  _TeamDraft? _a;
  _TeamDraft? _b;
  int _tossWinner = 0;
  var _tossDecision = TossDecision.bat;
  String? _error;
  var _starting = false;

  MatchRules get _rules {
    if (_preset case final preset?) return preset;
    final base = _customTwoInnings
        ? MatchRules.multiDay(days: _customDays, playersPerSide: _customPlayers)
        : MatchRules.custom(
            overs: _customOvers,
            playersPerSide: _customPlayers,
            bowlerLimit: switch (_oversPerBowler) {
              null => null,
              0 => const NoBowlerLimit(),
              final overs => FixedBowlerLimit(overs * 6),
            },
          );
    return base.copyWith(
      freeHitAfterNoBall: _freeHit,
      tieBreak: _superOver && !_customTwoInnings
          ? TieBreak.superOverRepeat
          : TieBreak.none,
      lastBatterCanBatAlone: _lastBatterAlone,
      lbwAllowed: _lbw,
      retireAtRuns: _retireAt == 0 ? null : _retireAt,
      wideRuns: _wideRuns,
      noBallRuns: _noBallRuns,
    );
  }

  @override
  void dispose() {
    _a?.dispose();
    _b?.dispose();
    super.dispose();
  }

  /// Starts from the last match: its rules and the two teams used most
  /// recently.
  void _prefill(List<_Saved> saved, MatchRules? rules) {
    if (_a != null) return;
    _a = saved.isEmpty
        ? _TeamDraft.blank('Team A')
        : _TeamDraft.from(saved.first);
    _b = saved.length < 2
        ? _TeamDraft.blank('Team B')
        : _TeamDraft.from(saved[1]);
    if (rules == null) return;
    for (final f in _formats) {
      if (f.name == rules.name) {
        _preset = f;
        return;
      }
    }
    _preset = null;
    _customPlayers = rules.playersPerSide.clamp(2, 11);
    _customTwoInnings = rules.isTwoInnings;
    _customDays = (rules.days ?? 2).clamp(1, 5);
    if (rules.ballsPerInnings case final balls?) {
      _customOvers = (balls ~/ 6).clamp(1, 50);
    }
    _oversPerBowler = switch (rules.bowlerLimit) {
      NoBowlerLimit() when _customPlayers >= 6 => 0,
      FixedBowlerLimit(:final balls) => balls ~/ 6,
      _ => null,
    };
    _freeHit = rules.freeHitAfterNoBall;
    _superOver = rules.tieBreak != TieBreak.none;
    _lastBatterAlone = rules.lastBatterCanBatAlone;
    _lbw = rules.lbwAllowed;
    _retireAt = rules.retireAtRuns ?? 0;
    _wideRuns = rules.wideRuns;
    _noBallRuns = rules.noBallRuns;
  }

  /// The side playing, exactly as long as the format needs.
  List<PlayerRef> _lineUp(_TeamDraft t) {
    final n = _rules.playersPerSide;
    t.fill(n);
    return [
      for (final (i, p) in t.players.take(n).indexed)
        PlayerRef(
          id: p.id,
          name: p.name.text.trim().isEmpty
              ? 'Player ${i + 1}'
              : p.name.text.trim(),
        ),
    ];
  }

  /// The side playing and everyone named on the bench.
  TeamSheet _squad(_TeamDraft t, TeamSheet playing) => TeamSheet(
    id: playing.id,
    name: playing.name,
    players: [
      ...playing.players,
      for (final p in t.players.skip(playing.players.length))
        if (p.name.text.trim().isNotEmpty)
          PlayerRef(id: p.id, name: p.name.text.trim()),
    ],
  );

  Future<void> _start() async {
    final a = _a!;
    final b = _b!;
    final nameA = _shown(a.name.text, 'Team A');
    final nameB = _shown(b.name.text, 'Team B');
    if (a.id == b.id || nameA.toLowerCase() == nameB.toLowerCase()) {
      setState(() => _error = 'Choose two different teams.');
      return;
    }
    final teamA = TeamSheet(id: a.id, name: nameA, players: _lineUp(a));
    final teamB = TeamSheet(id: b.id, name: nameB, players: _lineUp(b));
    final setup = MatchSetup(
      rules: _rules,
      teamA: teamA,
      teamB: teamB,
      toss: Toss(
        wonByTeamId: _tossWinner == 0 ? teamA.id : teamB.id,
        decision: _tossDecision,
      ),
    );
    final problems = setup.validate();
    if (problems.isNotEmpty) {
      setState(() => _error = problems.first);
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final db = ref.read(databaseProvider);
      final teams = ref.read(teamRepositoryProvider);
      final matches = ref.read(matchRepositoryProvider);
      await teams.save(_squad(a, teamA));
      await teams.save(_squad(b, teamB));
      await db.setSetting(
        _lastRulesKey,
        jsonEncode(MatchJson.rulesToJson(_rules)),
      );
      final id = await matches.create(setup);
      if (mounted) context.pushReplacement(Routes.match(id));
    } on Object {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error = 'The match could not be saved. Try again.';
      });
    }
  }

  /// Puts a saved team, or a new one, in place of [current].
  Future<void> _switchTeam(_TeamDraft current, List<_Saved> saved) async {
    final other = current == _a ? _b! : _a!;
    final choice = await showAppSheet<({_Saved? team})>(
      context,
      _TeamPicker(
        teams: [
          for (final t in saved)
            if (t.id != other.id && t.id != current.id) t,
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final next = choice.team == null
        ? _TeamDraft.blank('')
        : _TeamDraft.from(choice.team!);
    setState(() => current == _a ? _a = next : _b = next);
    // The fields being replaced are still on screen until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(savedTeamsProvider);
    final last = ref.watch(_lastRulesProvider);
    if (saved.hasValue && !last.isLoading) _prefill(saved.value!, last.value);
    final a = _a;
    final b = _b;
    final colors = context.colors;
    final teams = saved.value ?? const <_Saved>[];

    if (a == null || b == null) {
      return Scaffold(appBar: AppBar(title: const Text('New match')));
    }
    const inset = EdgeInsets.symmetric(horizontal: 20);
    return Scaffold(
      appBar: AppBar(title: const Text('New match')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // A short form, built in full so every field is reachable.
            child: SingleChildScrollView(
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle(
                      'Format',
                      padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                    ),
                    Padding(
                      padding: inset,
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final f in _formats)
                            ChoiceChip(
                              label: Text(f.name),
                              selected: _preset == f,
                              onSelected: (_) => setState(() => _preset = f),
                            ),
                          ChoiceChip(
                            label: const Text('Custom'),
                            selected: _preset == null,
                            onSelected: (_) => setState(() => _preset = null),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Text(
                        _summary(_rules),
                        style: TextStyle(color: colors.muted, fontSize: 14),
                      ),
                    ),
                    if (_preset == null) ...[
                      const SizedBox(height: 14),
                      Ruled(children: _customRules()),
                    ],
                    const SectionTitle('Teams'),
                    Ruled(
                      children: [
                        _TeamEditor(
                          key: Key('teamA-${a.id}'),
                          draft: a,
                          players: _rules.playersPerSide,
                          onSwitch: a.saved || teams.isNotEmpty
                              ? () => _switchTeam(a, teams)
                              : null,
                          onChanged: () => setState(() {}),
                        ),
                        const Divider(indent: 20),
                        _TeamEditor(
                          key: Key('teamB-${b.id}'),
                          draft: b,
                          players: _rules.playersPerSide,
                          onSwitch: b.saved || teams.isNotEmpty
                              ? () => _switchTeam(b, teams)
                              : null,
                          onChanged: () => setState(() {}),
                        ),
                      ],
                    ),
                    const SectionTitle('Toss'),
                    Padding(
                      padding: inset,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Won by',
                            style: TextStyle(color: colors.muted, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          _Segments(
                            labels: [
                              _shown(a.name.text, 'Team A'),
                              _shown(b.name.text, 'Team B'),
                            ],
                            selected: _tossWinner,
                            onSelected: (i) => setState(() => _tossWinner = i),
                          ),
                          const SizedBox(height: 14),
                          _Segments(
                            labels: const ['Chose to bat', 'Chose to bowl'],
                            selected: _tossDecision == TossDecision.bat ? 0 : 1,
                            onSelected: (i) => setState(
                              () => _tossDecision = i == 0
                                  ? TossDecision.bat
                                  : TossDecision.bowl,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(color: colors.line, width: colors.edge),
              ),
            ),
            child: SafeArea(
              top: false,
              child: ContentWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: colors.wicket,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      FilledButton(
                        key: const Key('startMatch'),
                        onPressed: _starting ? null : _start,
                        child: const Text('Start match'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _customRules() {
    final usual = _customPlayers < 6 ? 0 : (_customOvers / 5).ceil();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: _Segments(
          key: const Key('customInnings'),
          labels: const ['One innings', 'Two innings'],
          selected: _customTwoInnings ? 1 : 0,
          onSelected: (i) => setState(() => _customTwoInnings = i == 1),
        ),
      ),
      if (_customTwoInnings)
        _Stepper(
          key: const Key('customDays'),
          label: 'Days',
          value: _customDays,
          min: 1,
          max: 5,
          onChanged: (v) => setState(() => _customDays = v),
        )
      else
        _Stepper(
          key: const Key('customOvers'),
          label: 'Overs a side',
          value: _customOvers,
          min: 1,
          max: 50,
          onChanged: (v) => setState(() => _customOvers = v),
        ),
      _Stepper(
        key: const Key('customPlayers'),
        label: 'Players a side',
        value: _customPlayers,
        min: 2,
        max: 11,
        onChanged: (v) => setState(() => _customPlayers = v),
      ),
      ExpansionTile(
        key: const Key('houseRules'),
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: const Text('House rules'),
        subtitle: const Text('Wides, last batter, retiring and more'),
        children: [
          if (!_customTwoInnings)
            _Stepper(
              key: const Key('oversPerBowler'),
              label: 'Most overs per bowler',
              value: _oversPerBowler ?? usual,
              min: 0,
              max: _customOvers,
              zero: 'Any',
              onChanged: (v) => setState(() => _oversPerBowler = v),
            ),
          _Stepper(
            label: 'Runs for a wide',
            value: _wideRuns,
            min: 0,
            max: 5,
            onChanged: (v) => setState(() => _wideRuns = v),
          ),
          _Stepper(
            label: 'Runs for a no-ball',
            value: _noBallRuns,
            min: 0,
            max: 5,
            onChanged: (v) => setState(() => _noBallRuns = v),
          ),
          _Stepper(
            label: 'Batters retire at',
            value: _retireAt,
            min: 0,
            max: 100,
            step: 5,
            zero: 'Never',
            onChanged: (v) => setState(() => _retireAt = v),
          ),
          _switch(
            'Last batter can bat alone',
            _lastBatterAlone,
            (v) => _lastBatterAlone = v,
            key: const Key('lastBatterAlone'),
          ),
          _switch('LBW counts', _lbw, (v) => _lbw = v),
          _switch('Free hit after a no-ball', _freeHit, (v) => _freeHit = v),
          if (!_customTwoInnings)
            _switch('Super over if tied', _superOver, (v) => _superOver = v),
        ],
      ),
    ];
  }

  Widget _switch(
    String label,
    bool value,
    ValueChanged<bool> set, {
    Key? key,
  }) => SwitchListTile(
    key: key,
    title: Text(label),
    value: value,
    onChanged: (v) => setState(() => set(v)),
  );

  static String _shown(String name, String fallback) =>
      name.trim().isEmpty ? fallback : name.trim();

  static String _summary(MatchRules r) {
    final balls = r.ballsPerInnings;
    final perBowler = r.bowlerLimit.maxBalls(
      inningsBalls: balls,
      ballsPerOver: r.ballsPerOver,
    );
    if (r.isTwoInnings) {
      final days = r.days;
      return [
        if (days != null) days == 1 ? '1 day' : '$days days',
        'two innings each',
        '${r.playersPerSide} players',
        if (r.followOnMargin case final m?) 'follow-on at $m',
        'declarations',
      ].join(', ');
    }
    return [
      if (balls != null)
        r.ballsPerOver == 5
            ? '$balls balls a side'
            : '${balls ~/ r.ballsPerOver} overs a side',
      '${r.playersPerSide} players',
      if (perBowler != null)
        r.ballsPerOver == 5
            ? '$perBowler balls per bowler'
            : '${perBowler ~/ r.ballsPerOver} overs at most per bowler',
      if (r.freeHitAfterNoBall) 'free hit after a no-ball',
      if (r.tieBreak != TieBreak.none) 'super over if tied',
      if (r.lastBatterCanBatAlone) 'last batter can bat alone',
      if (!r.lbwAllowed) 'no LBW',
      if (r.retireAtRuns case final n?) 'batters retire at $n',
      if (r.wideRuns != 1) '${r.wideRuns} for a wide',
      if (r.noBallRuns != 1) '${r.noBallRuns} for a no-ball',
    ].join(', ');
  }
}

/// Two or more options, one selected; large targets for outdoor use.
class _Segments extends StatelessWidget {
  const _Segments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SegmentedButton<int>(
    segments: [
      for (var i = 0; i < labels.length; i++)
        ButtonSegment(
          value: i,
          label: Text(labels[i], overflow: TextOverflow.ellipsis),
        ),
    ],
    selected: {selected},
    showSelectedIcon: false,
    onSelectionChanged: (s) => onSelected(s.single),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.zero,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;

  /// Shown instead of 0, e.g. "Never".
  final String? zero;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 2, 8, 2),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Fewer',
          onPressed: value > min
              ? () => onChanged((value - step).clamp(min, max))
              : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 40),
          child: Text(
            value == 0 && zero != null ? zero! : '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton(
          tooltip: 'More',
          onPressed: value < max
              ? () => onChanged((value + step).clamp(min, max))
              : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
  );
}

/// Saved teams to choose from, or a new one.
class _TeamPicker extends StatelessWidget {
  const _TeamPicker({required this.teams});

  final List<_Saved> teams;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.only(bottom: 12),
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text(
          'Choose a team',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      ListTile(
        key: const Key('pickTeam-new'),
        leading: const Icon(Icons.add_rounded),
        title: const Text('New team'),
        onTap: () => Navigator.pop(context, (team: null)),
      ),
      for (final t in teams)
        ListTile(
          key: Key('pickTeam-${t.id}'),
          leading: const Icon(Icons.groups_outlined),
          title: Text(t.name),
          subtitle: Text(
            '${t.players.length} '
            '${t.players.length == 1 ? 'player' : 'players'}',
          ),
          onTap: () => Navigator.pop(context, (team: t)),
        ),
    ],
  );
}

/// One team: its name, with the players folded away until wanted.
class _TeamEditor extends StatefulWidget {
  const _TeamEditor({
    super.key,
    required this.draft,
    required this.players,
    required this.onChanged,
    required this.onSwitch,
  });

  final _TeamDraft draft;
  final int players;
  final VoidCallback onChanged;

  /// Null when there is nothing to switch to.
  final VoidCallback? onSwitch;

  @override
  State<_TeamEditor> createState() => _TeamEditorState();
}

class _TeamEditorState extends State<_TeamEditor> {
  var _open = false;

  // Long names still fit on the board, and the cloud accepts them.
  static final _length = [LengthLimitingTextInputFormatter(40)];

  void _move(int from, int to) {
    final list = widget.draft.players;
    list.insert(to, list.removeAt(from));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final draft = widget.draft..fill(widget.players);
    final n = widget.players;
    final named = draft.players
        .take(n)
        .where((p) => p.name.text.trim().isNotEmpty)
        .length;
    final nameField = TextField(
      controller: draft.name,
      inputFormatters: _length,
      autofocus: !draft.saved && draft.name.text.isEmpty,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: draft.saved ? 'Rename this team' : 'Team name',
      ),
      onChanged: (_) => widget.onChanged(),
    );
    final note = TextStyle(color: colors.muted, fontSize: 14);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: draft.saved
                    ? Text(
                        draft.name.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      )
                    : nameField,
              ),
              if (widget.onSwitch != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: TextButton(
                    key: Key('switchTeam-${draft.id}'),
                    onPressed: widget.onSwitch,
                    child: const Text('Switch'),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  named == 0
                      ? 'Player names are optional'
                      : '$named of $n players named',
                  style: note,
                ),
              ),
              TextButton(
                key: Key('players-${draft.id}'),
                onPressed: () => setState(() => _open = !_open),
                child: Text(_open ? 'Done' : 'Edit players'),
              ),
            ],
          ),
          if (_open) ...[
            const SizedBox(height: 4),
            if (draft.saved) ...[nameField, const SizedBox(height: 14)],
            for (final (i, p) in draft.players.indexed) ...[
              if (i == n)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Text('Not playing this match', style: note),
                ),
              Padding(
                key: ValueKey(p.id),
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: p.name,
                        inputFormatters: _length,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: i < n
                              ? 'Batting ${i + 1}'
                              : 'On the bench',
                          hintText: 'Player ${i + 1}',
                        ),
                      ),
                    ),
                    if (i >= n)
                      TextButton(
                        key: Key('bringIn-${p.id}'),
                        onPressed: () => _move(i, n - 1),
                        child: const Text('Bring in'),
                      )
                    else
                      IconButton(
                        tooltip: 'Bat one place higher',
                        onPressed: i == 0 ? null : () => _move(i, i - 1),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
