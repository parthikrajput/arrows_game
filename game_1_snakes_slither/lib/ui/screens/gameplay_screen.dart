// OWNER: UI agent. Gameplay: HUD, text line, board and booster cards.
// Spec: specs/ui/ui-ux-screens.md §4.6. [board] is a ready-made widget: placed
// in the remaining space, never wrapped in gesture detectors.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../board/board_canvas.dart' show BoardGlow;
import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

class GameplayScreen extends StatelessWidget {
  const GameplayScreen({
    super.key,
    required this.hud,
    required this.boosters,
    required this.board,
    required this.hammerMode,
    required this.onPause,
    required this.onBooster,
    required this.onCancelHammer,
    this.banner,
    this.bannerHeight = 0,
    this.previewBlocked = false,
  });

  /// The held snake cannot leave; explains the red preview line.
  final bool previewBlocked;

  final HudData hud;

  /// Always Hint, Shield, Hammer in that order.
  final List<BoosterButtonData> boosters;
  final Widget board;

  /// Show the banner "Tap a snake or rock · Cancel".
  final bool hammerMode;
  final VoidCallback onPause;
  final void Function(Booster b) onBooster;
  final VoidCallback onCancelHammer;

  /// Adaptive banner (L11+, no VIP). Its height is reserved even before the
  /// ad loads, so the board never jumps.
  final Widget? banner;
  final double bannerHeight;

  String _line(AppLocalizations l) {
    if (previewBlocked) return l.blockedTip;
    if (boosters.any((b) => b.booster == Booster.hint && b.active)) return l.hintTip;
    final intro = l.boardTip(hud.level);
    if (intro != null && hud.moves < 2) return intro;
    return hud.isHard && hud.moves == 0 ? l.hardLevelTip : l.tapSnakeSlide;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hard = hud.isHard;
    final pills = [
      if (hud.mongooseHp != null)
        Semantics(
          key: AppKeys.hudMongoose,
          label: l.mongooseHp('${hud.mongooseHp}'),
          excludeSemantics: true,
          child: PlainPill(
            height: 32,
            text: 'HP ${hud.mongooseHp}',
            leading: const Icon(Icons.pets_rounded, size: 18, color: Color(0xFF6E4A2A)),
          ),
        ),
      if (hud.gemsLeft != null)
        Semantics(
          key: AppKeys.hudGems,
          label: l.gemsLeft('${hud.gemsLeft}'),
          excludeSemantics: true,
          child: PlainPill(height: 32, text: '${hud.gemsLeft}', leading: const _GemIcon()),
        ),
    ];
    return Scaffold(
      key: AppKeys.gameplayScreen,
      backgroundColor: AppColors.paper,
      body: PaperBackground(
        style: PaperStyle.fern,
        child: SafeArea(
          child: CenteredColumn(
            child: LayoutBuilder(
              builder: (context, box) {
                // Short phones: smaller booster cards and no text line, so
                // the board keeps its cells.
                final room = box.maxHeight - bannerHeight;
                final compact = room < 640;
                final showLine = room >= 560 || hammerMode;
                return Column(
                  children: [
                    _Hud(hud: hud, onPause: onPause),
                    if (pills.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final (i, p) in pills.indexed) ...[if (i > 0) const SizedBox(width: 8), p],
                          ],
                        ),
                      ),
                    if (showLine)
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, pills.isEmpty ? (compact ? 12 : 30) : 10, 16, 0),
                        child: AnimatedSwitcher(
                          duration: AppMotion.base,
                          child: hammerMode
                              ? _HammerBanner(onCancel: onCancelHammer)
                              : FittedBox(
                                  key: ValueKey(_line(l)),
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _line(l),
                                    maxLines: 1,
                                    style: AppText.serif(
                                      19,
                                      height: 1.37,
                                      color: hard && hud.moves == 0 ? AppColors.hardText : AppColors.ink,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Align(
                          alignment: const Alignment(0, -.35),
                          child: BoardGlow(on: hard || hud.level == 500, child: board),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 9, 16, compact ? 10 : 18),
                      child: SizedBox(
                        height: compact ? 72 : 108,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final b in boosters) ...[
                              if (b != boosters.first) const SizedBox(width: 13),
                              Flexible(
                                child: _Highlight(
                                  on: b.highlight,
                                  radius: 13,
                                  child: _BoosterCard(data: b, compact: compact, onTap: () => onBooster(b.booster)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (bannerHeight > 0) ...[
                      // ≥ 8 dp gap and a divider between the boosters and the ad.
                      const SizedBox(height: 4),
                      const Divider(height: 4, thickness: 1, color: AppColors.divider),
                      SizedBox(height: bannerHeight, child: banner ?? const SizedBox.shrink()),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Small eight-sided ruby.
class _GemIcon extends StatelessWidget {
  const _GemIcon();
  @override
  Widget build(BuildContext context) => const CustomPaint(size: Size(18, 18), painter: _GemPainter());
}

class _GemPainter extends CustomPainter {
  const _GemPainter();
  @override
  void paint(Canvas canvas, Size size) {
    Path cut(double i) => Path()
      ..addPolygon([
        Offset(5 + i * .4, 1 + i),
        Offset(13 - i * .4, 1 + i),
        Offset(17 - i, 5 + i * .4),
        Offset(17 - i, 13 - i * .4),
        Offset(13 - i * .4, 17 - i),
        Offset(5 + i * .4, 17 - i),
        Offset(1 + i, 13 - i * .4),
        Offset(1 + i, 5 + i * .4),
      ], true);
    canvas.drawPath(cut(0), Paint()..color = const Color(0xFFB98A3A));
    canvas.drawPath(cut(1.3), Paint()..color = const Color(0xFFC5132F));
    canvas.drawPath(cut(4.2), Paint()..color = const Color(0xFFEE5A6C));
  }

  @override
  bool shouldRepaint(_GemPainter o) => false;
}

/// Pulsing gold ring a tutorial puts around a HUD part or booster.
class _Highlight extends StatefulWidget {
  const _Highlight({required this.on, required this.child, this.radius = 16});
  final bool on;
  final Widget child;
  final double radius;
  @override
  State<_Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<_Highlight> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Highlight old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.on && !AppMotion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = widget.on ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !widget.on
      ? widget.child
      : AnimatedBuilder(
          animation: _c,
          builder: (_, child) => DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(color: AppColors.gold.withValues(alpha: .55 + .45 * _c.value), width: 3),
              boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .45 * _c.value), blurRadius: 12)],
            ),
            child: child,
          ),
          child: widget.child,
        );
}

class _Hud extends StatelessWidget {
  const _Hud({required this.hud, required this.onPause});
  final HudData hud;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _Highlight(
                    on: hud.highlightMoves,
                    radius: 23,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 22),
                          child: SizedBox(
                            height: 42,
                            child: GoldEdge(
                              fill: kSageText,
                              radius: 21,
                              highlight: true,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 29, right: 13),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        hud.level == 0 ? l.dailyTile : l.levelN(hud.level),
                                        style: AppText.ui(15, weight: 700, color: AppColors.creamText, height: 1.2),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${hud.moves} ${l.movesWord}',
                                            style: AppText.ui(12.5, color: AppColors.creamText, height: 1.2),
                                          ),
                                          if (hud.isHard) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: AppColors.hardTag,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                l.hard,
                                                style: AppText.ui(
                                                  11,
                                                  weight: 700,
                                                  color: const Color(0xFFFFF4DC),
                                                  height: 1.2,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        RoundButton(
                          key: AppKeys.pauseButton,
                          label: l.pause,
                          onTap: onPause,
                          size: 46,
                          child: const LineIconView(LineIcon.pause, size: 22),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (hud.showHearts) ...[
                const SizedBox(width: 6),
                _Highlight(
                  on: hud.highlightHearts,
                  radius: 19,
                  child: _Hearts(hud: hud),
                ),
              ],
              const SizedBox(width: 6),
              CoinPill(coins: hud.coins),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hearts extends StatelessWidget {
  const _Hearts({required this.hud});
  final HudData hud;
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        context.l10n.heartsSemantic(hud.hearts, hud.maxHearts) +
        (hud.shieldCharges > 0 ? context.l10n.shellShieldSuffix(hud.shieldCharges) : ''),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          height: 36,
          child: GoldEdge(
            fill: kPale,
            radius: 14,
            width: 1.5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hud.shieldCharges > 0) ...[
                    const ArtIcon(Art.shell, size: 20),
                    Text('${hud.shieldCharges}', style: AppText.ui(14, weight: 700)),
                    const SizedBox(width: 4),
                  ],
                  for (var i = 0; i < hud.maxHearts; i++)
                    Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
                      child: AnimatedSwitcher(
                        duration: AppMotion.base,
                        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                        child: ArtIcon(
                          i < hud.hearts ? Art.heart : Art.heartEmpty,
                          key: ValueKey(i < hud.hearts),
                          size: hud.shieldCharges > 0 ? 20 : 25,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _HammerBanner extends StatelessWidget {
  const _HammerBanner({required this.onCancel});
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GoldEdge(
      fill: kPale,
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ArtIcon(Art.hammer, size: 28),
            const SizedBox(width: 8),
            Text(context.l10n.hammerPrompt, style: AppText.ui(16, weight: 700)),
            const SizedBox(width: 12),
            GameButton(
              key: AppKeys.hammerCancel,
              label: context.l10n.cancel,
              tone: ButtonTone.gold,
              expand: false,
              height: 36,
              fontSize: 15,
              onTap: onCancel,
            ),
          ],
        ),
      ),
    ),
  );
}

class _BoosterCard extends StatelessWidget {
  const _BoosterCard({required this.data, required this.compact, required this.onTap});
  final BoosterButtonData data;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = data;
    final l = context.l10n;
    final tappable = !b.locked && b.enabled;
    final buy = !b.locked && !b.capReached && b.count == 0;
    final name = l.boosterShort(b.booster);
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        b.locked ? l.opensAtL(b.unlockLevel) : name,
        maxLines: 1,
        style: AppText.ui(
          compact ? 14 : 16,
          weight: 700,
          color: b.active ? AppColors.brownOnGold : AppColors.creamText,
          height: 1.25,
        ),
      ),
    );
    final icon = ArtIcon(ArtIcon.booster(b.booster), size: compact ? 38 : 62, dim: b.locked);
    return Pressable(
      key: AppKeys.booster(b.booster.name),
      onTap: tappable ? onTap : null,
      semanticLabel: b.locked
          ? l.boosterOpensAt(name, b.unlockLevel)
          : b.capReached
          ? l.boosterUsed(name, b.cap, b.used)
          : buy
          ? l.boosterBuyMore(name)
          : l.boosterLeft(name, b.count),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 98),
        child: Opacity(
          opacity: b.locked || (b.enabled || b.active) ? 1 : .55,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              GoldEdge(
                fill: b.active ? kGoldButton : kSageText,
                radius: 13,
                highlight: true,
                shadow: b.active
                    ? const [BoxShadow(color: Color(0xB3FFCD5A), blurRadius: 16, spreadRadius: 3)]
                    : AppShadows.soft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: compact
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            icon,
                            const SizedBox(width: 2),
                            Flexible(child: label),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [icon, const SizedBox(height: 3), label],
                        ),
                ),
              ),
              if (b.locked)
                const Positioned(right: 5, top: 5, child: ArtIcon(Art.lock, size: 26))
              else
                Positioned(
                  top: -9,
                  right: -8,
                  child: _Badge(
                    text: b.capReached ? '${b.used}/${b.cap}' : (buy ? '+' : '${b.count}'),
                    gold: buy,
                    grey: b.capReached,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, this.gold = false, this.grey = false});
  final String text;
  final bool gold;
  final bool grey;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 26),
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: gold ? kGoldButton : null,
      color: gold ? null : (grey ? AppColors.inkMuted : AppColors.countBadge),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFD9B465), width: 2),
    ),
    child: Text(
      text,
      textScaler: TextScaler.noScaling,
      style: AppText.ui(14, weight: 700, color: gold ? AppColors.brownOnGold : const Color(0xFFFFF4D2), height: 1),
    ),
  );
}
