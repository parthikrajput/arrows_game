// OWNER: UI agent. Home in the moss and stone look: paper, Pip on his stone,
// tiles on both sides and one green PLAY NOW button.
// Spec: specs/ui/ui-ux-screens.md §4.3.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/ui_feedback.dart';
import '../../contracts/view_models.dart';
import '../l10n.dart';
import '../intro/intro_stage.dart';
import '../intro/jungle_dawn.dart' show kIntroPipKey;
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

const _dailyUnlockLevel = 15;
const _wheelUnlockLevel = 10;

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.data,
    required this.onPlay,
    required this.onOpenMap,
    required this.onOpenSettings,
    required this.onOpenShop,
    required this.onOpenWheel,
    this.onOpenDaily,
    this.onOpenLeaderboards,
    this.banner,
    this.bannerHeight = 0,
  });

  final HomeData data;
  final VoidCallback onPlay;
  final VoidCallback onOpenMap;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenShop;

  /// Only used when data.wheelUnlocked.
  final VoidCallback onOpenWheel;

  /// Daily Puzzle navigation callback.
  final VoidCallback? onOpenDaily;
  final VoidCallback? onOpenLeaderboards;

  /// Adaptive banner at the bottom; height reserved before it loads.
  final Widget? banner;
  final double bannerHeight;

  void _invite(BuildContext context) {
    final fb = UiFeedback.of(context);
    fb.sound(UiSound.tap);
    fb.haptic();
    showDialog<void>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (ctx) => PopupCard(
        children: [
          const ArtIcon(Art.gift, size: 110),
          const SizedBox(height: 8),
          InkHeading(context.l10n.inviteFriends, size: 28),
          const SizedBox(height: 4),
          const Flourish(),
          const SizedBox(height: 8),
          Text(context.l10n.inviteBody, textAlign: TextAlign.center, style: AppText.ui(16, height: 1.4)),
          const SizedBox(height: 12),
          RewardWell(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ArtIcon(Art.coin, size: 24),
                const SizedBox(width: 8),
                Text(context.l10n.plus200Coins, style: AppText.ui(17, weight: 700)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GameButton(
            label: context.l10n.shareLink,
            fontSize: 20,
            onTap: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.inviteCopied,
                    textAlign: TextAlign.center,
                    style: AppText.ui(15, color: AppColors.creamText),
                  ),
                  backgroundColor: AppColors.emerald,
                  behavior: SnackBarBehavior.floating,
                  shape: const StadiumBorder(),
                  duration: const Duration(milliseconds: 2500),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          GameButton(
            label: context.l10n.close,
            tone: ButtonTone.cream,
            height: 44,
            onTap: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final left = [
      _Tile(art: Art.gift, label: '+200', semantic: l.inviteSemantic, onTap: () => _invite(context)),
      _Tile(key: AppKeys.homeMap, art: Art.map, label: l.map, onTap: onOpenMap),
      if (onOpenLeaderboards != null)
        _Tile(key: AppKeys.homeRanks, art: Art.crown, label: l.ranks, onTap: onOpenLeaderboards),
    ];
    final right = [
      data.wheelUnlocked
          ? _Tile(
              key: AppKeys.homeWheel,
              art: Art.spin,
              label: data.freeSpinReady ? l.freeSpinTile : l.spinTile,
              semantic: data.freeSpinReady ? l.wheelFreeSpinSemantic : l.luckyLilyWheel,
              dot: data.freeSpinReady,
              onTap: onOpenWheel,
            )
          : _Tile(art: Art.spin, label: 'L$_wheelUnlockLevel', semantic: l.luckyLilyWheel, locked: true),
      _Tile(key: AppKeys.homeShop, art: Art.chest, label: l.shop, onTap: onOpenShop),
      data.dailyUnlocked
          ? _Tile(
              key: AppKeys.homeDaily,
              art: Art.daily,
              label: l.dailyTile,
              dot: !data.dailyCompleted,
              done: data.dailyCompleted,
              onTap: onOpenDaily,
            )
          : _Tile(art: Art.daily, label: 'L$_dailyUnlockLevel', semantic: l.dailyTile, locked: true),
    ];
    return Scaffold(
      key: AppKeys.homeScreen,
      backgroundColor: AppColors.paper,
      body: PaperBackground(
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: bannerHeight == 0,
                child: CenteredColumn(
                  child: Column(
                    children: [
                      IntroEntrance(
                        track: IntroTrack.top,
                        child: _TopBar(data: data, onOpenSettings: onOpenSettings, onOpenShop: onOpenShop),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (_, box) {
                            // Pip shrinks first on short phones.
                            final stone = math.min(
                              math.min(box.maxWidth * .78, 340.0),
                              (box.maxHeight - 150) / PipOnStone.heightFor(1),
                            );
                            return Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 34 * (box.maxHeight / 620).clamp(.2, 1),
                                  child: Center(
                                    child: IntroEntrance(
                                      track: IntroTrack.stone,
                                      child: PipOnStone(
                                        PipPose.idle,
                                        width: math.max(150, stone),
                                        pipKey: kIntroPipKey,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(left: 16, top: 46, child: _TileColumn(left, track: IntroTrack.left)),
                                Positioned(right: 16, top: 46, child: _TileColumn(right, track: IntroTrack.right)),
                              ],
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 244, maxWidth: 320),
                          child: IntroEntrance(
                            track: IntroTrack.button,
                            child: _PlayButton(data: data, onPlay: onPlay),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Above the phone's own navigation bar, never under it.
            if (bannerHeight > 0)
              SafeArea(
                top: false,
                child: SizedBox(height: bannerHeight, child: banner ?? const SizedBox.shrink()),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.data, required this.onPlay});
  final HomeData data;
  final VoidCallback onPlay;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final done = data.allCleared;
    return Semantics(
      label: done ? l.allLevelsCleared : l.playLevelN(data.nextLevel),
      button: true,
      enabled: !done,
      excludeSemantics: true,
      onTap: done ? null : onPlay,
      child: GameButton(
        key: AppKeys.homePlay,
        label: done ? l.moreLevelsSoon : l.playNow,
        height: 66,
        fontSize: done ? 18 : 26,
        onTap: done ? null : onPlay,
      ),
    );
  }
}

class _TileColumn extends StatelessWidget {
  const _TileColumn(this.tiles, {required this.track});
  final List<Widget> tiles;
  final IntroTrack track;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, t) in tiles.indexed) ...[
        if (i > 0) const SizedBox(height: 14),
        IntroEntrance(track: track, index: i, child: t),
      ],
    ],
  );
}

/// Side shortcut: art, short label, red dot when something is waiting.
class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.art,
    required this.label,
    this.semantic,
    this.onTap,
    this.dot = false,
    this.done = false,
    this.locked = false,
  });
  final Art art;
  final String label;
  final String? semantic;
  final VoidCallback? onTap;
  final bool dot;
  final bool done;
  final bool locked;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: locked ? null : onTap,
    semanticLabel: semantic ?? label,
    child: SizedBox(
      width: 66,
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: locked ? .55 : 1,
              child: GoldEdge(
                fill: kSageText,
                radius: 14,
                highlight: true,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ArtIcon(art, size: 40, dim: locked),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, maxLines: 1, style: AppText.ui(13, color: AppColors.creamText, height: 1.2)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (locked) const Positioned(right: 4, top: 4, child: ArtIcon(Art.lock, size: 22)),
          if (done)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.doneBottom,
                  border: Border.all(color: AppColors.goldMid, width: 1.5),
                ),
                child: const Icon(Icons.check_rounded, size: 14, color: AppColors.creamText),
              ),
            ),
          if (dot)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.dotTop, AppColors.dotBottom],
                  ),
                  border: Border.all(color: AppColors.creamText, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.data, required this.onOpenSettings, required this.onOpenShop});
  final HomeData data;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 3, 14, 0),
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          LevelAvatar(level: data.nextLevel),
          const Spacer(),
          if (data.vipActive)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                key: AppKeys.homeVipChip,
                height: 32,
                child: GoldEdge(
                  fill: kVip,
                  radius: 16,
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      child: Text('VIP', style: AppText.ui(14, weight: 700, color: AppColors.goldOnGreen)),
                    ),
                  ),
                ),
              ),
            ),
          CoinPill(coins: data.coins, onTap: onOpenShop),
          const SizedBox(width: 6),
          RoundButton(
            key: AppKeys.homeSettings,
            label: context.l10n.settings,
            onTap: onOpenSettings,
            child: const LineIconView(LineIcon.gear, size: 24),
          ),
        ],
      ),
    ),
  );
}

/// Pip's portrait with the player's level beside it.
class LevelAvatar extends StatelessWidget {
  const LevelAvatar({super.key, required this.level});
  final int level;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.levelN(level),
    excludeSemantics: true,
    child: SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: SizedBox(
              height: 36,
              child: GoldEdge(
                fill: kSageText,
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.only(left: 34, right: 14),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'Lv. $level',
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                      style: AppText.ui(17, weight: 700, color: AppColors.creamText),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox.square(
            dimension: 46,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: kGoldLine, boxShadow: AppShadows.soft),
              child: Padding(
                padding: EdgeInsets.all(2),
                child: ClipOval(child: ArtIcon(Art.facePip, size: 42)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
