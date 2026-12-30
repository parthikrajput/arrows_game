export 'daily_result_popup.dart';
export 'streak_saver_dialog.dart';

// OWNER: UI agent. Pause, Second Chance, Failed, Complete, mini shop, gift and
// chest (spec ui-ux-screens §4.10–4.15). Logic shows/hides them over a scrim;
// widgets only call callbacks.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/ui_feedback.dart';
import '../../contracts/view_models.dart';
import '../screens/settings_screen.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

String boosterName(Booster b) => switch (b) {
  Booster.hint => 'Glow Firefly',
  Booster.shield => 'Safety Shell',
  Booster.hammer => 'Magic Hammer',
};

class _Title extends StatelessWidget {
  const _Title(this.text, {this.size = 31});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: InkHeading(text, size: size),
      ),
      const SizedBox(height: 3),
      const Flourish(),
    ],
  );
}

class _Sub extends StatelessWidget {
  const _Sub(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(text, textAlign: TextAlign.center, style: AppText.ui(16, height: 1.35)),
  );
}

class _Announce extends StatefulWidget {
  const _Announce({required this.child, this.table = true});
  final Widget child;

  /// Show the dimmed table picture instead of the board.
  final bool table;
  @override
  State<_Announce> createState() => _AnnounceState();
}

class _AnnounceState extends State<_Announce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UiFeedback.of(context).sound(UiSound.popupOpen);
    });
  }

  @override
  Widget build(BuildContext context) => widget.table
      ? PaperBackground(
          style: PaperStyle.table,
          child: SizedBox.expand(child: SafeArea(child: widget.child)),
        )
      : widget.child;
}

/// Paper sheet at the bottom of the screen, over the visible board.
class _BottomSheet extends StatelessWidget {
  const _BottomSheet({required this.sheetKey, required this.children});
  final Key sheetKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: _Announce(
          table: false,
          child: Material(
            key: sheetKey,
            type: MaterialType.transparency,
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + MediaQuery.paddingOf(context).bottom),
              decoration: const BoxDecoration(
                color: AppColors.paper,
                image: DecorationImage(
                  image: AssetImage('assets/images/bg/paper.webp'),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(AppColors.popupWash, BlendMode.srcOver),
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppColors.gold, width: 3)),
                boxShadow: [BoxShadow(color: Color(0x6B3C3014), offset: Offset(0, -8), blurRadius: 28)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(color: AppColors.cardBorder, borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(height: 12),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Pause ──

class PausePopup extends StatelessWidget {
  const PausePopup({
    super.key,
    required this.settings,
    required this.onResume,
    required this.onRestart,
    required this.onMap,
    required this.onHome,
    required this.onToggle,
    this.level,
    this.moves,
  });
  final int? level;
  final int? moves;
  final SettingsData settings;
  final VoidCallback onResume;

  /// Logic asks for confirmation itself when moves > 0.
  final VoidCallback onRestart;
  final VoidCallback onMap;
  final VoidCallback onHome;
  final void Function(SettingKey) onToggle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget toggle(SettingKey k, bool on, String label) => Expanded(
      child: Semantics(
        toggled: on,
        label: label,
        excludeSemantics: true,
        child: Pressable(
          onTap: () => onToggle(k),
          child: SizedBox(
            height: 44,
            child: GoldEdge(
              fill: kSageLight,
              radius: 22,
              width: 1.5,
              child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(label, style: AppText.ui(16, color: const Color(0xFF37411F))),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SwitchTrack(on: on, compact: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return _Announce(
      child: PopupCard(
        key: AppKeys.pausePopup,
        hero: const PipOnStone(PipPose.curious, width: 180, sparkles: false),
        children: [
          _Title(l.paused),
          if (level != null) ...[
            const SizedBox(height: 8),
            PlainPill(text: l.levelMovesBadge(level!, moves), height: 32, fontSize: 14.5),
          ],
          const SizedBox(height: 16),
          GameButton(key: AppKeys.resume, label: l.resume, height: 58, fontSize: 24, onTap: onResume),
          const SizedBox(height: 10),
          GameButton(key: AppKeys.restart, label: l.restart, tone: ButtonTone.gold, height: 50, onTap: onRestart),
          const SizedBox(height: 14),
          Row(
            children: [
              // A Music switch comes back beside it once the game has tracks.
              toggle(SettingKey.sound, settings.sound, l.sound),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GameButton(label: l.map, tone: ButtonTone.cream, height: 46, onTap: onMap),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GameButton(label: l.home, tone: ButtonTone.cream, height: 46, onTap: onHome),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared by Pause and the Home settings screen.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.settings,
    required this.onToggle,
    this.reminders,
    this.onReminders,
    this.cloudSave,
  });
  final SettingsData settings;
  final void Function(SettingKey) onToggle;

  /// Picks the save note: null means this player can't use Play Games,
  /// so progress really is on this device only.
  final CloudSaveData? cloudSave;

  /// Null hides the "Daily reminders" row.
  final bool? reminders;
  final VoidCallback? onReminders;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, SettingKey k, bool v, {bool first = false}) =>
        SettingRow(icon: settingsIcon(k), label: label, value: v, onChanged: () => onToggle(k), first: first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionLabel(context.l10n.sectionGame),
        CreamCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Column(
            children: [
              row(context.l10n.sound, SettingKey.sound, settings.sound, first: true),
              row(context.l10n.haptics, SettingKey.haptics, settings.haptics),
              if (reminders case final on?)
                SettingRow(
                  key: AppKeys.settingsReminders,
                  icon: remindersIcon,
                  label: context.l10n.dailyReminders,
                  value: on,
                  onChanged: () => onReminders?.call(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionLabel(context.l10n.sectionComfort),
        CreamCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Column(
            children: [
              row(context.l10n.colourBlind, SettingKey.colourBlind, settings.colourBlind, first: true),
              row(context.l10n.reduceMotion, SettingKey.reducedMotion, settings.reducedMotion),
              row(context.l10n.brighterNights, SettingKey.brightNights, settings.brightNights),
              row(context.l10n.batterySaver, SettingKey.batterySaver, settings.batterySaver),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionLabel(context.l10n.sectionPrivacy),
        CreamCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: row(
            context.l10n.shareDiagnostics,
            SettingKey.shareDiagnostics,
            settings.shareDiagnostics,
            first: true,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          switch (cloudSave) {
            null => context.l10n.localSaveNote,
            CloudSaveData(linked: true) => context.l10n.cloudSaveNote,
            _ => context.l10n.localSaveNoteSignIn,
          },
          textAlign: TextAlign.center,
          style: AppText.nunito(13, color: AppColors.muted),
        ),
      ],
    );
  }
}

// ── Second Chance ──

class SecondChancePopup extends StatefulWidget {
  const SecondChancePopup({
    super.key,
    required this.data,
    required this.paused,
    required this.onWatchAd,
    required this.onRefill,
    required this.onDecline,
  });
  final SecondChanceData data;

  /// True while an ad or the shop is open: freeze the 10-second ring.
  final bool paused;
  final VoidCallback onWatchAd;
  final VoidCallback onRefill;

  /// Also call this when the countdown reaches 0.
  final VoidCallback onDecline;

  static const countdown = Duration(seconds: 10);

  @override
  State<SecondChancePopup> createState() => _SecondChancePopupState();
}

class _SecondChancePopupState extends State<SecondChancePopup> {
  int _left = SecondChancePopup.countdown.inSeconds;
  Timer? _t;

  /// The ring only counts while the player can see it; Android keeps timers
  /// running in the background, which would decline for them.
  bool _visible = true;
  late final AppLifecycleListener _life = AppLifecycleListener(
    onHide: () => _visible = false,
    onShow: () => _visible = true,
  );

  @override
  void initState() {
    super.initState();
    _life; // start listening
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.paused || !_visible) return;
      setState(() => _left--);
      if (_left > 0 && _left <= 3) UiFeedback.of(context).sound(UiSound.countdown);
      if (_left <= 0) {
        _t?.cancel();
        widget.onDecline();
      }
    });
  }

  @override
  void dispose() {
    _life.dispose();
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final total = SecondChancePopup.countdown.inSeconds;
    return _Announce(
      child: PopupCard(
        key: AppKeys.secondChancePopup,
        children: [
          _Title(context.l10n.pipNeedsBerry, size: 28),
          const SizedBox(height: 12),
          Semantics(
            label: context.l10n.secondsLeft(_left),
            child: SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: _left / total),
                    duration: const Duration(milliseconds: 900),
                    builder: (_, v, _) => CustomPaint(size: const Size.square(116), painter: _RingPainter(v)),
                  ),
                  const ArtIcon(Art.heart, size: 78),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      '$_left',
                      textScaler: TextScaler.noScaling,
                      style: AppText.ui(28, weight: 700, color: Colors.white, height: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          GameButton(
            key: AppKeys.watchAd,
            height: 58,
            fontSize: 20,
            leading: const LineIconView(LineIcon.video, size: 24, color: AppColors.goldOnGreen),
            label: d.adUsedForLevel
                ? context.l10n.usedForLevel
                : d.adAvailable
                ? context.l10n.watchAdHeart
                : context.l10n.adUnavailable,
            onTap: d.canWatchAd && !widget.paused ? widget.onWatchAd : null,
          ),
          const SizedBox(height: 12),
          _RefillButton(data: d, enabled: d.canRefill && !widget.paused, onTap: widget.onRefill),
          const SizedBox(height: 10),
          GameButton(
            key: AppKeys.noThanks,
            label: context.l10n.noThanks,
            tone: ButtonTone.cream,
            height: 42,
            onTap: widget.onDecline,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.reviveNote,
            textAlign: TextAlign.center,
            style: AppText.ui(13, color: AppColors.inkMuted, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _RefillButton extends StatelessWidget {
  const _RefillButton({required this.data, required this.enabled, required this.onTap});
  final SecondChanceData data;
  final bool enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.refillSemantic(data.refillCost, data.refillsLeft),
    button: true,
    enabled: enabled,
    excludeSemantics: true,
    onTap: enabled ? onTap : null,
    child: GameButton(
      key: AppKeys.refill,
      tone: ButtonTone.gold,
      height: 52,
      fontSize: 18,
      leading: const ArtIcon(Art.coin, size: 26),
      label: '${context.l10n.refillButton(data.refillCost)} ${context.l10n.leftCount(data.refillsLeft)}',
      onTap: enabled ? onTap : null,
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, 50, p..color = const Color(0xFFE2D9C0));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: 50),
      -math.pi / 2,
      2 * math.pi * v,
      false,
      p..color = const Color(0xFF2C8453),
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v;
}

// ── Level Failed ──

class LevelFailedPopup extends StatelessWidget {
  const LevelFailedPopup({
    super.key,
    required this.onRetry,
    required this.onHome,
    this.level,
    this.moves,
    this.tip = 'Tip: hold a snake to preview its path',
  });
  final VoidCallback onRetry;
  final VoidCallback onHome;
  final int? level;
  final int? moves;

  /// Rotating gameplay tip.
  final String tip;
  @override
  Widget build(BuildContext context) => _Announce(
    child: PopupCard(
      key: AppKeys.failedPopup,
      hero: const PipOnStone(PipPose.sad, width: 190, sparkles: false),
      children: [
        _Title(context.l10n.levelFailed, size: 33),
        const SizedBox(height: 8),
        Text(context.l10n.dontGiveUp, textAlign: TextAlign.center, style: AppText.ui(18, weight: 700)),
        _Sub(context.l10n.outOfBerries),
        const SizedBox(height: 12),
        TipBox(
          child: Text(tip, textAlign: TextAlign.center, style: AppText.ui(15, height: 1.35)),
        ),
        const SizedBox(height: 18),
        GameButton(key: AppKeys.retry, label: context.l10n.retry, height: 58, fontSize: 24, onTap: onRetry),
        const SizedBox(height: 10),
        GameButton(label: context.l10n.home, tone: ButtonTone.cream, height: 50, onTap: onHome),
      ],
    ),
  );
}

// ── Stuck ──

/// No order of moves can win any more (canvas Stuck.dc.html). Not a fail.
class StuckSheet extends StatelessWidget {
  const StuckSheet({super.key, required this.onRestart, required this.onHome});
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _BottomSheet(
      sheetKey: AppKeys.stuckSheet,
      children: [
        Row(
          children: [
            const PipView(PipPose.curious, width: 76),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.stuckTitle, style: AppText.serif(24)),
                  const SizedBox(height: 2),
                  Text(l.stuckSub, style: AppText.ui(15, weight: 700)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(l.stuckBody, style: AppText.ui(16, height: 1.4)),
        const SizedBox(height: 16),
        GameButton(key: AppKeys.stuckRestart, label: l.stuckRestart, height: 56, fontSize: 21, onTap: onRestart),
        const SizedBox(height: 10),
        GameButton(label: l.home, tone: ButtonTone.cream, height: 48, onTap: onHome),
      ],
    );
  }
}

// ── Level Complete ──

class LevelCompletePopup extends StatelessWidget {
  const LevelCompletePopup({
    super.key,
    required this.data,
    required this.adBusy,
    this.adAvailable = true,
    required this.onDouble,
    required this.onNext,
    required this.onMap,
  });
  final LevelCompleteData data;
  final bool adBusy;

  /// A rewarded ad is loaded; without one "Claim 2X" says so and is off.
  final bool adAvailable;
  final VoidCallback onDouble;

  /// Only shown when data.hasNext.
  final VoidCallback onNext;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    final fb = UiFeedback.of(context);
    Widget star(int i, double size, double angle) {
      final on = i < data.stars;
      return Transform.rotate(
        angle: angle,
        child: PopIn(
          delay: Duration(milliseconds: 250 + i * 200),
          onShown: on ? () => fb.sound(UiSound.starPop) : null,
          child: ArtIcon(on ? Art.star : Art.starEmpty, size: size),
        ),
      );
    }

    return _Announce(
      child: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: Confetti())),
          PopupCard(
            key: AppKeys.completePopup,
            hero: const PipOnStone(PipPose.happy, width: 150),
            children: [
              _Title(context.l10n.levelComplete, size: 33),
              const SizedBox(height: 6),
              Text(context.l10n.levelN(data.level), style: AppText.ui(15, color: AppColors.bronze, weight: 700)),
              const SizedBox(height: 14),
              Semantics(
                label: context.l10n.starsOfThree(data.stars),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    star(0, 58, -.21),
                    Padding(padding: const EdgeInsets.only(bottom: 14), child: star(1, 72, 0)),
                    star(2, 58, .21),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              RewardWell(
                height: 44,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ArtIcon(Art.coin, size: 30),
                    const SizedBox(width: 8),
                    Text('+${data.totalCoins}', style: AppText.ui(22, weight: 700)),
                  ],
                ),
              ),
              if (data.starBonus > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text.rich(
                    TextSpan(
                      style: AppText.nunito(14, color: AppColors.muted),
                      children: [
                        TextSpan(text: '+${data.clearCoins} '),
                        TextSpan(text: context.l10n.coinsWord, style: AppText.nunito(14)),
                        TextSpan(text: '   +${data.starBonus} '),
                        TextSpan(text: context.l10n.threeStarBonus, style: AppText.nunito(14)),
                      ],
                    ),
                  ),
                ),
              if (data.canDouble) ...[
                const SizedBox(height: 14),
                GameButton(
                  key: AppKeys.claimDouble,
                  tone: ButtonTone.gold,
                  height: 50,
                  fontSize: 18,
                  leading: const LineIconView(LineIcon.video, size: 22, color: AppColors.goldText),
                  label: adAvailable || adBusy
                      ? context.l10n.claim2x(data.clearCoins * 2)
                      : context.l10n.adUnavailable,
                  onTap: adBusy || !adAvailable ? null : onDouble,
                ),
              ],
              const SizedBox(height: 18),
              if (data.hasNext) ...[
                GameButton(
                  key: AppKeys.next,
                  label: context.l10n.next,
                  leading: const LineIconView(LineIcon.play, color: AppColors.goldOnGreen),
                  height: 58,
                  fontSize: 24,
                  onTap: onNext,
                ),
                const SizedBox(height: 10),
              ],
              GameButton(
                key: AppKeys.completeMap,
                label: context.l10n.map,
                tone: ButtonTone.cream,
                height: 44,
                onTap: onMap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Falling paper confetti (ssConfetti). Off with reduced motion.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  // One 5 s shower, then the animation stops instead of looping for as long
  // as the popup stays open.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || AppMotion.reduced(context) || PipView.stillOnly) return;
    _started = true;
    _c.forward().whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context) || PipView.stillOnly || _c.isCompleted) return const SizedBox.shrink();
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_c.value)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static const _colors = [
    Color(0xFF83A852),
    Color(0xFFE6BE69),
    Color(0xFFBCCD96),
    Color(0xFFD9AA4D),
    Color(0xFF6B9040),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 24; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final speed = .7 + rnd.nextDouble() * .6;
      final phase = rnd.nextDouble();
      final p = (t * speed + phase) % 1;
      final y = -40 + p * (size.height + 80);
      final x = x0 + math.sin(p * 6 + i) * 18;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p * 9 + i);
      final gold = i % _colors.length == 1 || i % _colors.length == 3;
      final p0 = Paint()..color = _colors[i % _colors.length].withValues(alpha: .9);
      gold
          ? canvas.drawCircle(Offset.zero, 3, p0)
          : canvas.drawPath(
              Path()
                ..moveTo(0, -9)
                ..quadraticBezierTo(6, -1, 0, 9)
                ..quadraticBezierTo(-6, -1, 0, -9),
              p0,
            );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}

// ── Mini shop ──

class MiniShopSheet extends StatelessWidget {
  const MiniShopSheet({
    super.key,
    required this.data,
    required this.onBuySingle,
    required this.onBuyPack,
    required this.onClose,
  });
  final MiniShopData data;
  final VoidCallback onBuySingle;
  final VoidCallback onBuyPack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    Widget tile(int qty, int price, VoidCallback onTap) {
      final ok = data.coins >= price;
      return Expanded(
        child: Pressable(
          onTap: ok ? onTap : null,
          semanticLabel: context.l10n.boosterForCoins(context.l10n.boosterName(data.booster), price, qty),
          child: Opacity(
            opacity: ok ? 1 : .55,
            child: CreamCard(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
              child: Column(
                children: [
                  ArtIcon(ArtIcon.booster(data.booster), size: 76),
                  const SizedBox(height: 2),
                  Text('× $qty', style: AppText.serif(20)),
                  const SizedBox(height: 8),
                  IgnorePointer(
                    child: ExcludeSemantics(
                      child: GameButton(
                        label: '$price',
                        tone: ButtonTone.gold,
                        height: 40,
                        fontSize: 17,
                        leading: const ArtIcon(Art.coin, size: 22),
                        onTap: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _BottomSheet(
      sheetKey: AppKeys.miniShop,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.outOfBooster(context.l10n.boosterName(data.booster)),
                style: AppText.serif(23),
              ),
            ),
            CoinPill(coins: data.coins),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            tile(1, data.singlePrice, onBuySingle),
            const SizedBox(width: 12),
            tile(3, data.packPrice, onBuyPack),
          ],
        ),
        const SizedBox(height: 14),
        GameButton(label: context.l10n.close, tone: ButtonTone.cream, height: 48, onTap: onClose),
      ],
    );
  }
}

// ── Jungle Gift Basket / Treasure Chest ──

class GiftBasketPopup extends StatefulWidget {
  const GiftBasketPopup({super.key, required this.data, required this.onCollect});

  /// Rewards are already in the wallet; this is the reveal.
  final GiftBasketData data;
  final VoidCallback onCollect;

  @override
  State<GiftBasketPopup> createState() => _GiftBasketPopupState();
}

class _GiftBasketPopupState extends State<GiftBasketPopup> {
  bool _open = false;

  void _reveal() {
    UiFeedback.of(context).sound(UiSound.giftOpen);
    setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final items = <Widget>[
      _Reward(icon: const ArtIcon(Art.coin, size: 40), label: '+${d.coins}'),
      for (final e in d.boosters.entries)
        _Reward(icon: ArtIcon(ArtIcon.booster(e.key), size: 44), label: '+${e.value}'),
    ];
    return _Announce(
      child: Stack(
        children: [
          if (_open) const Positioned.fill(child: IgnorePointer(child: Confetti())),
          PopupCard(
            key: AppKeys.giftBasket,
            badge: context.l10n.levelN(d.level),
            children: [
              _Title(d.isChest ? context.l10n.treasureChest : context.l10n.giftBasket, size: 26),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: AppMotion.popupIn,
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: _open
                    ? Wrap(
                        key: const ValueKey('open'),
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: items,
                      )
                    : Pressable(
                        key: const ValueKey('closed'),
                        onTap: _reveal,
                        semanticLabel: context.l10n.tapToOpen,
                        child: Column(
                          children: [
                            Bob(
                              period: const Duration(milliseconds: 1600),
                              child: ArtIcon(d.isChest ? Art.chest : Art.gift, size: d.isChest ? 180 : 160),
                            ),
                            Text(context.l10n.tapToOpen, style: AppText.nunito(14, color: AppColors.muted)),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 18),
              GameButton(
                key: AppKeys.giftCollect,
                label: context.l10n.collect,
                height: 58,
                fontSize: 24,
                onTap: widget.onCollect,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Reward extends StatelessWidget {
  const _Reward({required this.icon, required this.label});
  final Widget icon;
  final String label;
  @override
  Widget build(BuildContext context) => PopIn(
    child: Container(
      width: 84,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: AppColors.well, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          SizedBox(height: 46, child: Center(child: icon)),
          const SizedBox(height: 4),
          Text(label, style: AppText.fredoka(18)),
        ],
      ),
    ),
  );
}
