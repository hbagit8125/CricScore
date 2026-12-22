import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/router.dart';
import '../../auth/auth_providers.dart';
import '../../core/preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/scoreboard.dart';
import '../../core/ui/ui.dart';
import '../../data/local/app_database.dart';
import '../../data/match_repository.dart';
import '../../data/providers.dart';
import '../../sync/sync_providers.dart';
import '../scoring/scoring_logic.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final matches = ref.watch(matchListProvider);
    final list = matches.value ?? const <MatchSummary>[];
    // Matches being played first, then the rest, each most recent first.
    final live = [
      for (final m in list)
        if (m.status == MatchStatus.inProgress) m,
    ];
    final done = [
      for (final m in list)
        if (m.status == MatchStatus.complete) m,
    ];
    void newMatch() => context.push(Routes.newMatch);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ColoredBox(
                    color: colors.board,
                    child: SafeArea(
                      bottom: false,
                      child: ContentWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(20, 14, 8, 14),
                              child: Row(
                                children: [
                                  Expanded(child: Wordmark()),
                                  _SyncIndicator(),
                                  _AccountMenu(),
                                ],
                              ),
                            ),
                            if (live.isNotEmpty) _LiveBoard(match: live.first),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ContentWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (matches.hasError && !matches.hasValue)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Saved matches could not be loaded. Close the '
                              'app and open it again.',
                            ),
                          )
                        else if (matches.hasValue && list.isEmpty)
                          const _EmptyState(),
                        if (live.length > 1) ...[
                          const SectionTitle('Also in progress'),
                          _MatchRows(matches: live.sublist(1)),
                        ],
                        if (done.isNotEmpty) ...[
                          const SectionTitle('Finished matches'),
                          _MatchRows(matches: done),
                        ],
                        const _Version(),
                      ],
                    ),
                  ),
                ],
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
                    // One yellow button on the screen: the likely next step.
                    child: live.isEmpty
                        ? FilledButton(
                            onPressed: newMatch,
                            child: const Text('New match'),
                          )
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                            ),
                            onPressed: newMatch,
                            child: const Text('New match'),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No matches yet', style: text.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Pick a format, name the teams and start scoring. Every ball is '
            'saved on this phone, with or without a signal, and backed up to '
            'your account.',
            style: text.bodyMedium?.copyWith(color: context.colors.muted),
          ),
        ],
      ),
    );
  }
}

/// The match being played, on the scoreboard at the top of the screen.
class _LiveBoard extends ConsumerWidget {
  const _LiveBoard({required this.match});

  final MatchSummary match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    void open() => context.push(Routes.match(match.id));
    final live = ref.watch(liveMatchProvider(match.id)).value;
    final inn = live?.state.currentInnings;
    final playing = inn != null && inn.batters.isNotEmpty;
    final detail = TextStyle(color: colors.boardMuted, fontSize: 15);
    return Material(
      color: colors.board,
      child: InkWell(
        key: Key('match-${match.id}'),
        onTap: open,
        onLongPress: () => _confirmDelete(context, ref, match),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 8, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Tag('Live', fill: colors.accent, ink: colors.onAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      match.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onBoard,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _MatchMenu(match: match, color: colors.boardMuted),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (playing) ...[
                      const SizedBox(height: 4),
                      ScorePlates(
                        runs: inn.runs,
                        wickets: inn.wickets,
                        height: 88,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${live!.setup.team(inn.battingTeamId).name}, '
                        '${oversLabel(inn)}, ${match.format}',
                        style: detail,
                      ),
                      if (chaseLine(inn) ?? leadLine(live.state)
                          case final line?)
                        Text(
                          line,
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ] else
                      Text('${match.summary}, ${match.format}', style: detail),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('continueScoring'),
                      onPressed: open,
                      child: const Text('Continue scoring'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchRows extends ConsumerWidget {
  const _MatchRows({required this.matches});

  final List<MatchSummary> matches;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return Ruled(
      children: [
        for (final (i, m) in matches.indexed) ...[
          if (i > 0) const Divider(indent: 20),
          InkWell(
            key: Key('match-${m.id}'),
            onTap: () => context.push(
              m.status == MatchStatus.inProgress
                  ? Routes.match(m.id)
                  : Routes.scorecard(m.id),
            ),
            onLongPress: () => _confirmDelete(context, ref, m),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.summary,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m.title,
                          style: TextStyle(fontSize: 15, color: colors.muted),
                        ),
                        Text(
                          '${m.format}, ${dayName(m.updatedAt)}',
                          style: TextStyle(fontSize: 14, color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                  _MatchMenu(match: m, color: colors.muted),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "today", "yesterday", "21 Dec" or "21 Dec 2025".
String dayName(DateTime when, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final local = when.toLocal();
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  if (days == 0) return 'today';
  if (days == 1) return 'yesterday';
  const months = [
    ...['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
    ...['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  ];
  final date = '${local.day} ${months[local.month - 1]}';
  return local.year == today.year ? date : '$date ${local.year}';
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  MatchSummary match,
) async {
  final repo = ref.read(matchRepositoryProvider);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this match?'),
      content: Text(
        '${match.title} will be deleted from this device and your '
        'account. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirmDelete'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            backgroundColor: context.colors.wicket,
            foregroundColor: context.colors.onSemantic,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok == true) await repo.delete(match.id);
}

class _MatchMenu extends ConsumerWidget {
  const _MatchMenu({required this.match, required this.color});

  final MatchSummary match;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<void>(
    key: Key('matchMenu-${match.id}'),
    tooltip: 'Options for ${match.title}',
    icon: Icon(Icons.more_vert, color: color),
    itemBuilder: (context) => [
      if (match.status == MatchStatus.complete)
        PopupMenuItem<void>(
          onTap: () => context.push(Routes.match(match.id)),
          child: const Text('Open scoring'),
        )
      else
        PopupMenuItem<void>(
          onTap: () => context.push(Routes.scorecard(match.id)),
          child: const Text('Scorecard'),
        ),
      PopupMenuItem<void>(
        key: const Key('deleteMatch'),
        onTap: () => _confirmDelete(context, ref, match),
        child: const Text('Delete'),
      ),
    ],
  );
}

/// A small cloud icon: hidden when all is uploaded.
class _SyncIndicator extends ConsumerWidget {
  const _SyncIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return switch (ref.watch(syncControllerProvider)) {
      SyncStatus.idle => const SizedBox.shrink(),
      SyncStatus.syncing => Tooltip(
        message: 'Saving to the cloud',
        child: Icon(
          Icons.cloud_upload_outlined,
          semanticLabel: 'Saving to the cloud',
          color: colors.boardMuted,
        ),
      ),
      SyncStatus.offline => Tooltip(
        message:
            'Offline. Matches are saved on this device and will upload '
            'when you reconnect.',
        child: Icon(
          Icons.cloud_off_outlined,
          semanticLabel: 'Offline',
          color: colors.accent,
        ),
      ),
    };
  }
}

class _AccountMenu extends ConsumerWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    return PopupMenuButton<void>(
      tooltip: 'Account',
      icon: Icon(Icons.account_circle_outlined, color: context.colors.onBoard),
      itemBuilder: (context) => [
        PopupMenuItem<void>(enabled: false, child: Text(user?.label ?? '')),
        PopupMenuItem<void>(
          key: const Key('display'),
          onTap: () => showAppSheet<void>(context, const _DisplaySheet()),
          child: const Text('Display'),
        ),
        PopupMenuItem<void>(
          onTap: () => ref.read(authServiceProvider).signOut(),
          child: const Text('Sign out'),
        ),
      ],
    );
  }
}

/// Theme and keypad hand, kept on this device.
class _DisplaySheet extends ConsumerWidget {
  const _DisplaySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider).value ?? const Preferences();
    final controller = ref.read(preferencesProvider.notifier);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Display', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            SegmentedButton<ThemeChoice>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeChoice.system, label: Text('Auto')),
                ButtonSegment(value: ThemeChoice.dark, label: Text('Dark')),
                ButtonSegment(value: ThemeChoice.light, label: Text('Light')),
                ButtonSegment(
                  value: ThemeChoice.outdoor,
                  label: Text('Outdoor', key: Key('themeOutdoor')),
                ),
              ],
              selected: {prefs.theme},
              onSelectionChanged: (v) => controller.setTheme(v.single),
            ),
            const SizedBox(height: 8),
            Text(
              'Outdoor is high contrast for bright sunshine.',
              style: TextStyle(color: context.colors.muted, fontSize: 14),
            ),
            SwitchListTile(
              key: const Key('leftHanded'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Left-handed keypad'),
              subtitle: const Text('Wicket and undo on the left'),
              value: prefs.leftHanded,
              onChanged: controller.setLeftHanded,
            ),
          ],
        ),
      ),
    );
  }
}

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

/// "Version 0.3.0 (build 57)", so testers can tell builds apart.
class _Version extends ConsumerWidget {
  const _Version();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(_packageInfoProvider).value;
    if (info == null) return const SizedBox(height: 24);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Text(
        'Version ${info.version} (build ${info.buildNumber})',
        key: const Key('version'),
        style: TextStyle(color: context.colors.muted, fontSize: 13),
      ),
    );
  }
}
