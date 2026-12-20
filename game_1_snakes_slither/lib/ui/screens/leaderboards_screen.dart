// OWNER: UI agent. Canvas: Leaderboards.dc.html.
import 'package:flutter/material.dart';

import '../../contracts/app_keys.dart';
import '../../models/leaderboard_entry.dart';
import '../../services/leaderboard_service.dart';
import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

typedef LeaderboardFetcher = Future<LeaderboardFetchResult> Function(LeaderboardTab tab, int myValue);

class LeaderboardsScreen extends StatefulWidget {
  const LeaderboardsScreen({
    super.key,
    required this.highestLevel,
    required this.totalStars,
    required this.streakDays,
    required this.online,
    required this.onOpenBoard,
    required this.onBack,
    this.initialTab = LeaderboardTab.highestLevel,
    this.entries,
    this.currentUserRank,
    this.onFetch,
  });

  final int highestLevel;
  final int totalStars;
  final int streakDays;

  /// Play Games / Game Center is set up for this build.
  final bool online;

  /// 0 Highest Level, 1 Total Stars, 2 Streak Days: opens the platform board.
  final void Function(int tab) onOpenBoard;
  final VoidCallback onBack;

  /// Optional overrides for testing / preloaded data.
  final LeaderboardTab initialTab;
  final List<LeaderboardEntry>? entries;
  final int? currentUserRank;
  final LeaderboardFetcher? onFetch;

  @override
  State<LeaderboardsScreen> createState() => _LeaderboardsScreenState();
}

class _LeaderboardsScreenState extends State<LeaderboardsScreen> {
  late LeaderboardTab _tab = widget.initialTab;
  bool _loading = false;
  String? _error;
  List<LeaderboardEntry>? _remoteEntries;
  int? _remoteRank;

  bool get _usesLiveFetch => widget.entries == null && (widget.onFetch != null || LeaderboardService.isSupported);

  @override
  void initState() {
    super.initState();
    if (_usesLiveFetch) {
      _loadRemote();
    }
  }

  int _myValueFor(LeaderboardTab tab) => switch (tab) {
    LeaderboardTab.highestLevel => widget.highestLevel,
    LeaderboardTab.totalStars => widget.totalStars,
    LeaderboardTab.streakDays => widget.streakDays,
  };

  Future<void> _loadRemote() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetcher =
          widget.onFetch ?? (LeaderboardTab tab, int myVal) => LeaderboardService.fetchLeaderboard(tab, myValue: myVal);
      final res = await fetcher(_tab, _myValueFor(_tab));
      if (!mounted) return;
      setState(() {
        _remoteEntries = res.top50;
        _remoteRank = res.userRank;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load global leaderboard.';
        _loading = false;
      });
    }
  }

  void _selectTab(LeaderboardTab next) {
    if (_tab == next) return;
    setState(() => _tab = next);
    if (_usesLiveFetch) {
      _loadRemote();
    }
  }

  LeaderboardEntry _currentUserEntry() => LeaderboardEntry(
    uid: LeaderboardService.currentUid ?? 'local-user',
    playerName: context.l10n.you,
    snakeColor: 'green',
    highestLevel: widget.highestLevel,
    totalStars: widget.totalStars,
    streakDays: widget.streakDays,
    isCurrentUser: true,
  );

  List<LeaderboardEntry> _resolvedEntries(LeaderboardEntry me) {
    final source = widget.entries ?? _remoteEntries ?? _buildPreviewEntries(me);
    final sorted = List<LeaderboardEntry>.from(source);
    sorted.sort((a, b) {
      final primary = b.primaryValue(_tab).compareTo(a.primaryValue(_tab));
      if (primary != 0) return primary;
      return b.totalStars.compareTo(a.totalStars);
    });
    return sorted.take(50).toList();
  }

  int? _resolvedRank(List<LeaderboardEntry> top50, LeaderboardEntry me) {
    if (widget.currentUserRank != null) return widget.currentUserRank;
    if (_remoteRank != null) return _remoteRank;
    final idx = top50.indexWhere((e) => e.isCurrentUser || e.uid == me.uid);
    if (idx >= 0) return idx + 1;
    return _myValueFor(_tab) > 0 ? top50.length + 12 : null;
  }

  List<LeaderboardEntry> _buildPreviewEntries(LeaderboardEntry me) {
    const colors = ['green', 'red', 'blue', 'yellow', 'purple'];
    const names = [
      'EmeraldViper',
      'JungleKing',
      'GoldCobra',
      'MossRunner',
      'CanopyFox',
      'LeafDash',
      'RiverBoa',
      'SunAdder',
      'VineTail',
      'FernSlither',
    ];
    final samples = <LeaderboardEntry>[
      for (var i = 0; i < names.length; i++)
        LeaderboardEntry(
          uid: 'sample-$i',
          playerName: names[i],
          snakeColor: colors[i % colors.length],
          highestLevel: 240 - (i * 18),
          totalStars: 620 - (i * 45),
          streakDays: 42 - (i * 3),
        ),
    ];
    if (!samples.any((e) => e.uid == me.uid)) {
      samples.add(me);
    }
    return samples;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tabs = [
      (LeaderboardTab.highestLevel, 'level', l.highestLv),
      (LeaderboardTab.totalStars, 'stars', l.stars),
      (LeaderboardTab.streakDays, 'streak', l.streak),
    ];
    final me = _currentUserEntry();
    final top50 = _resolvedEntries(me).take(50).toList();
    final myRank = _resolvedRank(top50, me);
    final podium = top50.take(3).toList();
    final rest = top50.length > 3 ? top50.sublist(3) : const <LeaderboardEntry>[];

    return Scaffold(
      key: AppKeys.leaderboardsScreen,
      body: CreamBackground(
        leaves: false,
        child: SafeArea(
          child: CenteredColumn(
            child: Column(
              children: [
                ScreenHeader(
                  title: l.leaderboards,
                  onBack: widget.onBack,
                  trailing: _usesLiveFetch
                      ? RoundButton(
                          label: 'Refresh',
                          onTap: _loading ? null : _loadRemote,
                          child: const SizedBox.square(dimension: 20, child: CustomPaint(painter: _RefreshPainter())),
                        )
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SegmentTabs<LeaderboardTab>(
                    items: [for (final (v, id, label) in tabs) (v, AppKeys.leaderboardTab(id), label)],
                    value: _tab,
                    onPick: _selectTab,
                  ),
                ),
                Expanded(child: _buildBody(context, l, podium, rest)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: _StickyYourRankCard(
                    rank: myRank,
                    entry: me,
                    tab: _tab,
                    valueLabel: fmt(_myValueFor(_tab)),
                    subtitle: switch (_tab) {
                      LeaderboardTab.highestLevel => l.highestLevelCleared,
                      LeaderboardTab.totalStars => l.totalStars,
                      LeaderboardTab.streakDays => l.totalStreakDays,
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, dynamic l, List<LeaderboardEntry> podium, List<LeaderboardEntry> rest) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.emerald));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CreamCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PipView(PipPose.sad, width: 110),
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppText.nunito(15, color: AppColors.text),
                ),
                const SizedBox(height: 14),
                GameButton(key: AppKeys.leaderboardsSignIn, label: 'Retry', onTap: _loadRemote),
              ],
            ),
          ),
        ),
      );
    }

    if (podium.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No scores yet. Clear a level to claim #1!',
            textAlign: TextAlign.center,
            style: AppText.nunito(15, color: AppColors.muted),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      children: [
        _TopPodium(entries: podium, tab: _tab),
        if (rest.isNotEmpty) const SizedBox(height: 14),
        for (var i = 0; i < rest.length; i++) ...[
          _LeaderboardRow(rank: i + 4, entry: rest[i], tab: _tab),
          if (i < rest.length - 1) const SizedBox(height: 8),
        ],
        if (widget.online) ...[
          const SizedBox(height: 16),
          GameButton(
            key: AppKeys.leaderboardsSignIn,
            label: (l.openPlayGames as String).replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim(),
            onTap: () => widget.onOpenBoard(_tab.index),
          ),
        ],
      ],
    );
  }
}

class _TopPodium extends StatelessWidget {
  const _TopPodium({required this.entries, required this.tab});

  final List<LeaderboardEntry> entries;
  final LeaderboardTab tab;

  @override
  Widget build(BuildContext context) {
    final first = entries.isNotEmpty ? entries[0] : null;
    final second = entries.length > 1 ? entries[1] : null;
    final third = entries.length > 2 ? entries[2] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: second != null ? _PodiumCard(rank: 2, entry: second, tab: tab, height: 136) : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: first != null
              ? _PodiumCard(rank: 1, entry: first, tab: tab, height: 158, featured: true)
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: third != null ? _PodiumCard(rank: 3, entry: third, tab: tab, height: 126) : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _MedalBadge extends StatelessWidget {
  const _MedalBadge({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final (colors, rim, shadow) = switch (rank) {
      1 => ([const Color(0xFFFFE57F), const Color(0xFFD6A83F)], const Color(0xFFB3831E), const Color(0x66D6A83F)),
      2 => ([const Color(0xFFF3F6FA), const Color(0xFFB0BEC5)], const Color(0xFF78909C), const Color(0x4478909C)),
      _ => ([const Color(0xFFF2C18D), const Color(0xFFC67D43)], const Color(0xFF8D5122), const Color(0x448D5122)),
    };
    final size = rank == 1 ? 30.0 : 26.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        border: Border.all(color: rim, width: 1.5),
        boxShadow: [BoxShadow(color: shadow, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Text('$rank', style: AppText.fredoka(rank == 1 ? 15 : 13, color: const Color(0xFF2B2111))),
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.rank,
    required this.entry,
    required this.tab,
    required this.height,
    this.featured = false,
  });

  final int rank;
  final LeaderboardEntry entry;
  final LeaderboardTab tab;
  final double height;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final borderColor = featured
        ? AppColors.gold
        : entry.isCurrentUser
        ? AppColors.emerald
        : rank == 2
        ? const Color(0xFF9AA39F)
        : const Color(0xFFB9794A);
    return Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        gradient: featured ? kPale : kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: featured ? 2.5 : 2),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _MedalBadge(rank: rank),
          const SizedBox(height: 6),
          _SnakeBadge(entry: entry, size: featured ? 32 : 26),
          const SizedBox(height: 6),
          Text(
            entry.playerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.nunito(12, color: AppColors.text),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _MetricValue(entry: entry, tab: tab, size: featured ? 18 : 16),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.entry, required this.tab});

  final int rank;
  final LeaderboardEntry entry;
  final LeaderboardTab tab;

  @override
  Widget build(BuildContext context) {
    final highlight = entry.isCurrentUser;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: highlight ? kPale : kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? AppColors.emeraldGlow : AppColors.cardBorder, width: highlight ? 2 : 1.2),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text('#$rank', style: AppText.fredoka(15, color: highlight ? AppColors.forest : AppColors.muted)),
          ),
          _SnakeBadge(entry: entry, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.playerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.nunito(14, color: AppColors.text),
            ),
          ),
          const SizedBox(width: 8),
          _MetricValue(entry: entry, tab: tab, size: 16),
        ],
      ),
    );
  }
}

class _StickyYourRankCard extends StatelessWidget {
  const _StickyYourRankCard({
    required this.rank,
    required this.entry,
    required this.tab,
    required this.valueLabel,
    required this.subtitle,
  });

  final int? rank;
  final LeaderboardEntry entry;
  final LeaderboardTab tab;
  final String valueLabel;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return GoldEdge(
      fill: kVip,
      radius: 16,
      shadow: AppShadows.card,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(12)),
              child: Text(rank != null ? '#$rank' : '#—', style: AppText.fredoka(16, color: AppColors.creamText)),
            ),
            const SizedBox(width: 10),
            _SnakeBadge(entry: entry, size: 32, ringColor: AppColors.goldMid),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Your Rank', style: AppText.nunito(11, color: AppColors.goldOnGreen)),
                Text(
                  entry.playerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.fredoka(16, color: AppColors.creamText),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tab == LeaderboardTab.totalStars) ...[
                        const ArtIcon(Art.star, size: 18),
                        const SizedBox(width: 4),
                      ],
                      Text(valueLabel, style: AppText.fredoka(20, color: AppColors.creamText)),
                    ],
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.nunito(11, color: AppColors.goldOnGreen),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.entry, required this.tab, required this.size});

  final LeaderboardEntry entry;
  final LeaderboardTab tab;
  final double size;

  @override
  Widget build(BuildContext context) {
    final val = fmt(entry.primaryValue(tab));
    return switch (tab) {
      LeaderboardTab.highestLevel => Text('Lv.$val', style: AppText.fredoka(size, color: AppColors.text)),
      LeaderboardTab.totalStars => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArtIcon(Art.star, size: size + 4),
          Text(' $val', style: AppText.fredoka(size, color: AppColors.text)),
        ],
      ),
      LeaderboardTab.streakDays => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArtIcon(Art.flame, size: size + 4),
          Text(' $val', style: AppText.fredoka(size, color: AppColors.text)),
        ],
      ),
    };
  }
}

class _SnakeBadge extends StatelessWidget {
  const _SnakeBadge({required this.entry, required this.size, this.ringColor});

  final LeaderboardEntry entry;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final file = switch (entry.resolvedSnakeColor.name) {
      'blue' || 'teal' => 'blue',
      'yellow' || 'orange' => 'gold',
      'red' || 'pink' => 'ruby',
      'purple' => 'violet',
      _ => 'green',
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: kWell,
        border: Border.all(color: ringColor ?? AppColors.gold, width: 1.6),
      ),
      padding: EdgeInsets.all(size * .07),
      child: Image.asset(
        'assets/images/icons/face_$file.webp',
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

class _RefreshPainter extends CustomPainter {
  const _RefreshPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = AppColors.iconGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawArc(Rect.fromCircle(center: const Offset(12, 12), radius: 8.4), -.5, 5.2, false, p);
    canvas.drawPath(
      Path()
        ..moveTo(20.6, 2.8)
        ..lineTo(19.6, 8)
        ..lineTo(14.4, 7),
      p,
    );
  }

  @override
  bool shouldRepaint(_RefreshPainter o) => false;
}
