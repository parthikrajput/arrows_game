// OWNER: UI agent. Canvas: Home.dc.html.
// Premium 3D Jungle Gaming UI with Royal Gold & Emerald Theme.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/ui_feedback.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

/// Phase 1 has 500 levels; the Levels card shows progress against it.
const _phaseLevels = 500;
const _dailyUnlockLevel = 15;

/// Color Theme Constants (Premium Green + Royal Gold)
const _kForestGreen = Color(0xFF123D29);
const _kEmerald = Color(0xFF247A45);
const _kEmeraldBright = Color(0xFF38B46C);
const _kEmeraldLip = Color(0xFF0E4225);
const _kRoyalGold = Color(0xFFD6A83F);
const _kGoldHighlight = Color(0xFFFFE082);
const _kGoldLip = Color(0xFF9E741A);
const _kIvory = Color(0xFFF4EEDC);
const _kMintText = Color(0xFFB5D8C3);
const _kJungleObsidian = Color(0xFF091C12);
const _kJungleDeepMid = Color(0xFF0F2B1C);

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

  /// Only shown when data.wheelUnlocked.
  final VoidCallback onOpenWheel;

  /// Daily Puzzle navigation callback.
  final VoidCallback? onOpenDaily;
  final VoidCallback? onOpenLeaderboards;

  /// Adaptive banner under the nav; height reserved before it loads.
  final Widget? banner;
  final double bannerHeight;

  void _showReferralDialog(BuildContext context) {
    final fb = UiFeedback.of(context);
    fb.sound(UiSound.tap);
    fb.haptic();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_kJungleDeepMid, _kJungleObsidian],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _kRoyalGold, width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x99000000), offset: Offset(0, 12), blurRadius: 32),
              BoxShadow(color: Color(0x33247A45), offset: Offset(0, 4), blurRadius: 16),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const RadialGradient(colors: [_kGoldHighlight, _kRoyalGold]),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66D6A83F), blurRadius: 16, offset: Offset(0, 4)),
                  ],
                ),
                child: const ArtIcon(Art.gift, size: 36),
              ),
              const SizedBox(height: 14),
              Text(
                context.l10n.inviteFriends,
                style: AppText.fredoka(22, color: _kIvory),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.inviteBody,
                textAlign: TextAlign.center,
                style: AppText.nunito(14, color: _kMintText),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0x4D000000),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _kRoyalGold.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ArtIcon(Art.coin, size: 24),
                    const SizedBox(width: 8),
                    Text(context.l10n.plus200Coins, style: AppText.fredoka(18, color: _kGoldHighlight)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Pressable(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x2BFFFFFF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0x3DFFFFFF)),
                        ),
                        child: Text(context.l10n.close, style: AppText.nunito(15, color: _kIvory)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Pressable(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.inviteCopied,
                              style: AppText.nunito(14, color: Colors.white),
                            ),
                            backgroundColor: _kEmerald,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_kEmeraldBright, _kEmerald]),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kGoldHighlight),
                          boxShadow: const [
                            BoxShadow(color: Color(0x40000000), offset: Offset(0, 4), blurRadius: 8),
                          ],
                        ),
                        child: Text(context.l10n.shareLink, style: AppText.fredoka(16, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleared = data.allCleared ? _phaseLevels : (data.nextLevel - 1).clamp(0, _phaseLevels);
    return Scaffold(
      key: AppKeys.homeScreen,
      body: _JungleGamingBackground(
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: CenteredColumn(
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          // 1. TOP BAR: Profile, Settings, VIP & Currency (Improvements #4, #7)
                          _HomeTopBar(
                            data: data,
                            onOpenSettings: onOpenSettings,
                            onOpenShop: onOpenShop,
                          ),

                          // 2. MASCOT HERO STAGE: 3D Snake & Royal Gold Platform (Improvements #1, #11, #12)
                          const Expanded(child: _MascotHeroStage()),

                          // 3. PLAY BUTTON: 3D Emerald & Royal Gold button (Improvements #3, #10, #11, #12)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                            child: _GlowPulse(
                              enabled: !data.allCleared,
                              child: _PremiumPlayButton(
                                key: AppKeys.homePlay,
                                nextLevel: data.nextLevel,
                                allCleared: data.allCleared,
                                onTap: data.allCleared ? null : onPlay,
                              ),
                            ),
                          ),

                          // 4. LEVELS & DAILY CHALLENGE CARDS: Frosted glass & gold highlights (Improvements #5, #9, #10, #11, #13)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                            child: _HomeCardsRow(
                              cleared: cleared,
                              data: data,
                              onOpenMap: onOpenMap,
                              onOpenDaily: onOpenDaily,
                            ),
                          ),
                        ],
                      ),

                      // 5. FREE GIFT / INVITE SHORTCUT (Improvement #14)
                      Positioned(
                        left: 16,
                        top: 66,
                        child: _InviteButton(onTap: () => _showReferralDialog(context)),
                      ),

                      // 6. LUCKY LILY WHEEL BUTTON (Improvements #8, #13)
                      if (data.wheelUnlocked)
                        Positioned(
                          right: 16,
                          top: 66,
                          child: _WheelButton(ready: data.freeSpinReady, onTap: onOpenWheel),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // 7. BOTTOM NAVIGATION (Improvements #6, #10, #11)
            _BottomNav(
              onShop: onOpenShop,
              onMap: onOpenMap,
              onSettings: onOpenSettings,
              onRanks: onOpenLeaderboards,
            ),

            // 8. AD BANNER CONTAINER: Seamless jungle aesthetic (Improvement #15)
            if (bannerHeight > 0)
              Container(
                height: bannerHeight,
                decoration: const BoxDecoration(
                  color: _kJungleObsidian,
                  border: Border(top: BorderSide(color: Color(0x33247A45))),
                ),
                child: banner ?? const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// IMPROVEMENT #2: Premium Jungle Gaming Background with Depth & Sunbeams
// =============================================================================

class _JungleGamingBackground extends StatefulWidget {
  const _JungleGamingBackground({required this.child});
  final Widget child;

  @override
  State<_JungleGamingBackground> createState() => _JungleGamingBackgroundState();
}

class _JungleGamingBackgroundState extends State<_JungleGamingBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _ambientController.stop();
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF07190F),
            _kForestGreen,
            Color(0xFF0F2E1E),
            _kJungleObsidian,
          ],
          stops: [0.0, 0.35, 0.7, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle atmospheric jungle texture
          Positioned.fill(
            child: Opacity(
              opacity: 0.14,
              child: Image.asset(
                'assets/images/map_bg.jpg',
                fit: BoxFit.cover,
                repeat: ImageRepeat.repeatY,
              ),
            ),
          ),

          // Cinematic Sunbeams / God Rays sweeping from jungle canopy
          Positioned.fill(
            child: CustomPaint(
              painter: _SunbeamsPainter(),
            ),
          ),

          // Ambient floating fireflies / spore particles
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ambientController,
              builder: (ctx, _) => CustomPaint(
                painter: _JungleParticlesPainter(
                  progress: _ambientController.value,
                ),
              ),
            ),
          ),

          // Deep tropical foliage silhouettes in corners
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _TropicalFoliagePainter(),
              ),
            ),
          ),

          // Vignette edge shading
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.15,
                    colors: [
                      Colors.transparent,
                      Color(0x33000000),
                      Color(0x88000000),
                    ],
                    stops: [0.55, 0.85, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Foreground screen content
          widget.child,
        ],
      ),
    );
  }
}

/// Custom painter for soft sunbeams streaming from the canopy
class _SunbeamsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x18FFE082),
          Color(0x0CFFE082),
          Colors.transparent,
        ],
        stops: [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    // Beam 1
    path.moveTo(size.width * 0.15, 0);
    path.lineTo(size.width * 0.32, 0);
    path.lineTo(size.width * 0.05, size.height * 0.85);
    path.lineTo(-size.width * 0.1, size.height * 0.85);
    path.close();

    // Beam 2 (Main center beam)
    path.moveTo(size.width * 0.45, 0);
    path.lineTo(size.width * 0.65, 0);
    path.lineTo(size.width * 0.85, size.height * 0.95);
    path.lineTo(size.width * 0.65, size.height * 0.95);
    path.close();

    // Beam 3
    path.moveTo(size.width * 0.78, 0);
    path.lineTo(size.width * 0.92, 0);
    path.lineTo(size.width * 1.15, size.height * 0.75);
    path.lineTo(size.width * 1.02, size.height * 0.75);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ambient firefly/spore particles drifting in the forest
class _JungleParticlesPainter extends CustomPainter {
  _JungleParticlesPainter({required this.progress});
  final double progress;

  static final List<math.Point<double>> _basePoints = [
    const math.Point(0.12, 0.20),
    const math.Point(0.28, 0.35),
    const math.Point(0.42, 0.18),
    const math.Point(0.68, 0.25),
    const math.Point(0.85, 0.38),
    const math.Point(0.18, 0.62),
    const math.Point(0.75, 0.70),
    const math.Point(0.32, 0.78),
    const math.Point(0.55, 0.55),
    const math.Point(0.90, 0.15),
    const math.Point(0.08, 0.85),
    const math.Point(0.62, 0.88),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final goldGlow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final emeraldGlow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (var i = 0; i < _basePoints.length; i++) {
      final bp = _basePoints[i];
      final yOffset = ((bp.y - progress + 1.0) % 1.0) * size.height;
      final xOffset = (bp.x + math.sin((progress * 2 * math.pi) + i) * 0.03) * size.width;
      final pulse = (math.sin((progress * 4 * math.pi) + (i * 1.2)) + 1.0) / 2.0;

      final isGold = i % 2 == 0;
      final color = isGold ? _kGoldHighlight : _kEmeraldBright;
      final alpha = (0.35 + 0.5 * pulse).clamp(0.0, 1.0);

      final paint = isGold ? goldGlow : emeraldGlow;
      paint.color = color.withValues(alpha: alpha);

      // Glow halo
      canvas.drawCircle(Offset(xOffset, yOffset), 3.5 + 2.0 * pulse, paint);

      // Core particle
      final corePaint = Paint()..color = Colors.white.withValues(alpha: alpha * 0.9);
      canvas.drawCircle(Offset(xOffset, yOffset), 1.5, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _JungleParticlesPainter oldDelegate) => oldDelegate.progress != progress;
}

/// Tropical foliage silhouettes in corners for cinematic depth
class _TropicalFoliagePainter extends CustomPainter {
  const _TropicalFoliagePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x3805170D),
          Color(0x180E3821),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // Top-left foliage
    final tlPath = Path();
    tlPath.moveTo(0, 0);
    tlPath.quadraticBezierTo(size.width * 0.28, size.height * 0.04, size.width * 0.35, size.height * 0.12);
    tlPath.quadraticBezierTo(size.width * 0.15, size.height * 0.14, 0, size.height * 0.22);
    tlPath.close();
    canvas.drawPath(tlPath, leafPaint);

    // Top-right foliage
    final trPath = Path();
    trPath.moveTo(size.width, 0);
    trPath.quadraticBezierTo(size.width * 0.72, size.height * 0.04, size.width * 0.65, size.height * 0.12);
    trPath.quadraticBezierTo(size.width * 0.85, size.height * 0.14, size.width, size.height * 0.22);
    trPath.close();
    canvas.drawPath(trPath, leafPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================
// IMPROVEMENT #1: Premium Snake Character with 3D Royal Gold Platform
// =============================================================================

class _MascotHeroStage extends StatefulWidget {
  const _MascotHeroStage();

  @override
  State<_MascotHeroStage> createState() => _MascotHeroStageState();
}

class _MascotHeroStageState extends State<_MascotHeroStage> with TickerProviderStateMixin {
  late final AnimationController _idleController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  late final AnimationController _tapBounceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _idleController.stop();
    } else if (!_idleController.isAnimating) {
      _idleController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _tapBounceController.dispose();
    super.dispose();
  }

  void _onPipTap() {
    final fb = UiFeedback.of(context);
    fb.sound(UiSound.tap);
    fb.haptic();
    _tapBounceController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        final stageWidth = (box.maxHeight * 0.90).clamp(140.0, 310.0);
        final platformWidth = stageWidth * 0.92;
        final platformHeight = platformWidth * 0.26;

        return Center(
          child: SizedBox(
            width: stageWidth,
            height: box.maxHeight,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // 1. Ambient Golden-Emerald Radiant Aura behind Character
                Positioned(
                  bottom: platformHeight * 0.75,
                  child: Container(
                    width: stageWidth * 0.95,
                    height: stageWidth * 0.95,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color(0x66D6A83F),
                          Color(0x38247A45),
                          Colors.transparent,
                        ],
                        stops: [0.0, 0.48, 0.85],
                      ),
                    ),
                  ),
                ),

                // 2. 3D Royal Gold Pedestal & Platform
                Positioned(
                  bottom: 12,
                  child: _RoyalGoldPlatform(
                    width: platformWidth,
                    height: platformHeight,
                  ),
                ),

                // 3. Interactive 3D Mascot Character (Pip)
                Positioned(
                  bottom: platformHeight * 0.38,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_idleController, _tapBounceController]),
                    builder: (ctx, child) {
                      final t = _idleController.value;
                      final bounceT = _tapBounceController.value;
                      final bounceY = math.sin(bounceT * math.pi) * -18.0;

                      final bobY = math.sin(t * math.pi) * -7.0 + bounceY;
                      final scale = 1.0 + (math.sin(t * math.pi) * 0.015) + (bounceT > 0 ? (math.sin(bounceT * math.pi) * 0.06) : 0.0);
                      final sway = math.sin(t * math.pi) * 0.018;

                      return Transform.translate(
                        offset: Offset(0, bobY),
                        child: Transform.rotate(
                          angle: sway,
                          child: Transform.scale(
                            scale: scale,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: GestureDetector(
                      onTap: _onPipTap,
                      behavior: HitTestBehavior.opaque,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.asset(
                            'assets/images/pip_platform.png',
                            width: stageWidth * 0.90,
                            semanticLabel: context.l10n.pipPlatform,
                          ),
                          // Subtle 3D volumetric scale light highlight
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    center: const Alignment(-0.25, -0.35),
                                    radius: 0.7,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.12),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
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
          ),
        );
      },
    );
  }
}

/// 3D Stepped Royal Gold Pedestal
class _RoyalGoldPlatform extends StatelessWidget {
  const _RoyalGoldPlatform({required this.width, required this.height});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Base Ground Shadow
          Positioned(
            bottom: 0,
            child: Container(
              width: width * 0.95,
              height: height * 0.45,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.elliptical(200, 40)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xCC000000),
                    blurRadius: 24,
                    spreadRadius: 2,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
            ),
          ),

          // Platform 3D Cylindrical Stepped Body
          Positioned(
            bottom: height * 0.08,
            child: Container(
              width: width * 0.92,
              height: height * 0.65,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(220, 50)),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _kGoldHighlight,
                    _kRoyalGold,
                    _kGoldLip,
                    Color(0xFF5E430B),
                  ],
                  stops: [0.0, 0.35, 0.75, 1.0],
                ),
                border: Border.all(color: _kGoldHighlight.withValues(alpha: 0.8), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), offset: Offset(0, 6), blurRadius: 12),
                ],
              ),
            ),
          ),

          // Platform Top Golden Dais Disc
          Positioned(
            bottom: height * 0.28,
            child: Container(
              width: width * 0.90,
              height: height * 0.50,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(220, 50)),
                gradient: const RadialGradient(
                  center: Alignment(0.0, -0.3),
                  radius: 0.8,
                  colors: [
                    Color(0xFFFFF7C2),
                    _kGoldHighlight,
                    _kRoyalGold,
                    _kGoldLip,
                  ],
                  stops: [0.0, 0.3, 0.7, 1.0],
                ),
                border: Border.all(color: Colors.white, width: 2.0),
              ),
            ),
          ),

          // Ground Tropical Emerald Leaves around Pedestal
          Positioned(
            left: 0,
            bottom: 4,
            child: _FoliageBadge(isLeft: true, size: height * 0.75),
          ),
          Positioned(
            right: 0,
            bottom: 4,
            child: _FoliageBadge(isLeft: false, size: height * 0.75),
          ),
        ],
      ),
    );
  }
}

class _FoliageBadge extends StatelessWidget {
  const _FoliageBadge({required this.isLeft, required this.size});
  final bool isLeft;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.rotationY(isLeft ? 0 : math.pi),
      child: SizedBox(
        width: size * 0.9,
        height: size * 0.6,
        child: CustomPaint(
          painter: _PedestalLeafPainter(),
        ),
      ),
    );
  }
}

class _PedestalLeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_kEmeraldBright, _kEmerald, _kEmeraldLip],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    path.moveTo(0, size.height);
    path.quadraticBezierTo(size.width * 0.2, size.height * 0.1, size.width, 0);
    path.quadraticBezierTo(size.width * 0.5, size.height * 0.6, 0, size.height);
    path.close();

    canvas.drawPath(path, leafPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================
// IMPROVEMENT #3: Play Button Redesign (3D Emerald & Royal Gold)
// =============================================================================

class _PremiumPlayButton extends StatelessWidget {
  const _PremiumPlayButton({
    super.key,
    required this.nextLevel,
    required this.allCleared,
    required this.onTap,
  });

  final int nextLevel;
  final bool allCleared;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final r = BorderRadius.circular(22);

    return Pressable(
      onTap: onTap,
      semanticLabel: allCleared ? context.l10n.allLevelsCleared : context.l10n.playLevelN(nextLevel),
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: enabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF2EA25F),
                    _kEmerald,
                    Color(0xFF145530),
                  ],
                  stops: [0.0, 0.45, 1.0],
                )
              : const LinearGradient(
                  colors: [Color(0xFF7A8B80), Color(0xFF5A6B60)],
                ),
          border: Border.all(
            color: enabled ? _kRoyalGold : const Color(0xFF9EAFA5),
            width: 2.5,
          ),
          boxShadow: enabled
              ? [
                  const BoxShadow(color: _kEmeraldLip, offset: Offset(0, 5)),
                  const BoxShadow(color: _kGoldLip, offset: Offset(0, 2)),
                  const BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 10),
                    blurRadius: 20,
                  ),
                  const BoxShadow(
                    color: Color(0x40247A45),
                    offset: Offset(0, 4),
                    blurRadius: 14,
                  ),
                ]
              : const [
                  BoxShadow(color: Color(0xFF45554B), offset: Offset(0, 4)),
                ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Top Inner Specular Highlight Line
            if (enabled)
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  border: const Border(
                    top: BorderSide(color: Color(0x80FFFFFF), width: 2),
                  ),
                ),
              ),

            // Continuous Sweeping Metallic Shine
            if (enabled) ShineSweep(radius: r),

            // Button Content: Play Icon & Rich Gaming Typography
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!allCleared) ...[
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const RadialGradient(
                          colors: [_kGoldHighlight, _kRoyalGold],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: const [
                          BoxShadow(color: Color(0x55000000), offset: Offset(0, 2), blurRadius: 4),
                        ],
                      ),
                      child: const LineIconView(LineIcon.play, size: 20, color: _kJungleObsidian),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          allCleared ? context.l10n.moreLevelsSoon : context.l10n.playNow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.fredoka(
                            allCleared ? 20 : 22,
                            color: _kIvory,
                          ).copyWith(
                            shadows: const [
                              Shadow(color: Color(0x99000000), offset: Offset(0, 2), blurRadius: 4),
                            ],
                          ),
                        ),
                        if (!allCleared)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: const Color(0x3D000000),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _kRoyalGold.withValues(alpha: 0.6), width: 1),
                            ),
                            child: Text(
                              context.l10n.levelNUpper(nextLevel),
                              style: AppText.nunito(
                                11,
                                color: _kGoldHighlight,
                                spacing: 0.8,
                              ),
                            ),
                          ),
                      ],
                    ),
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

// =============================================================================
// IMPROVEMENT #4, #7: Top Bar (Profile, Settings, VIP, Currency)
// =============================================================================

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.data,
    required this.onOpenSettings,
    required this.onOpenShop,
  });

  final HomeData data;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          // Profile Avatar Pill (Improvement #7)
          _ProfileAvatarPill(level: data.nextLevel),

          const SizedBox(width: 8),

          // Settings Button (Round emerald glass)
          RoundButton(
            key: AppKeys.homeSettings,
            label: context.l10n.settings,
            onTap: onOpenSettings,
            size: 40,
            child: const LineIconView(LineIcon.gear, size: 22, color: _kEmeraldBright),
          ),

          const Spacer(),

          // VIP Chip
          if (data.vipActive)
            Container(
              key: AppKeys.homeVipChip,
              height: 32,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF9C27B0), Color(0xFF673AB7)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kGoldHighlight, width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x667E57C2), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ArtIcon(Art.star, size: 14),
                  const SizedBox(width: 4),
                  Text('VIP', style: AppText.fredoka(13, color: Colors.white)),
                ],
              ),
            ),

          // Premium Coin Pill (Improvement #4)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: _kRoyalGold, width: 1.5),
              boxShadow: const [
                BoxShadow(color: Color(0x40000000), offset: Offset(0, 3), blurRadius: 6),
                BoxShadow(color: Color(0x33D6A83F), offset: Offset(0, 1), blurRadius: 4),
              ],
            ),
            child: CoinPill(coins: data.coins, onTap: onOpenShop, dark: true),
          ),
        ],
      ),
    );
  }
}

/// Profile Avatar Pill on Top Left
class _ProfileAvatarPill extends StatelessWidget {
  const _ProfileAvatarPill({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 3, right: 8),
      decoration: BoxDecoration(
        color: const Color(0x990C2417),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kRoyalGold, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x40000000), offset: Offset(0, 2), blurRadius: 6),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const RadialGradient(colors: [_kGoldHighlight, _kRoyalGold]),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/pip_hero.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.person, color: _kJungleObsidian, size: 18),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(context.l10n.levelShortDot(level), style: AppText.fredoka(12, color: _kGoldHighlight)),
        ],
      ),
    );
  }
}

// =============================================================================
// IMPROVEMENT #14: Free Gift / Invite Friends Floating Button
// =============================================================================

class _InviteButton extends StatelessWidget {
  const _InviteButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Bob(
      period: const Duration(milliseconds: 2800),
      child: Pressable(
        onTap: onTap,
        semanticLabel: context.l10n.inviteSemantic,
        child: SizedBox(
          width: 66,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const RadialGradient(
                        colors: [Color(0xFF1B4E34), Color(0xFF0C2417)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kRoyalGold, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66000000), offset: Offset(0, 8), blurRadius: 18),
                        BoxShadow(color: Color(0x40D6A83F), offset: Offset(0, 2), blurRadius: 8),
                      ],
                    ),
                    child: const ArtIcon(Art.gift, size: 38),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_kGoldHighlight, _kRoyalGold],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white, width: 1),
                        boxShadow: const [
                          BoxShadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 4),
                        ],
                      ),
                      child: Text(
                        '+200 🪙',
                        style: AppText.fredoka(10, color: _kJungleObsidian),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// IMPROVEMENT #5: Levels & Daily Challenge Cards (Frosted Glass & Gold Highlights)
// =============================================================================

class _HomeCardsRow extends StatelessWidget {
  const _HomeCardsRow({
    required this.cleared,
    required this.data,
    required this.onOpenMap,
    required this.onOpenDaily,
  });

  final int cleared;
  final HomeData data;
  final VoidCallback onOpenMap;
  final VoidCallback? onOpenDaily;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Levels Card
        Expanded(
          child: Pressable(
            key: AppKeys.homeMap,
            onTap: onOpenMap,
            semanticLabel: context.l10n.levelsSemantic(cleared, _phaseLevels),
            child: _GlassGamingCard(
              icon: const LineIconView(LineIcon.map, color: _kIvory),
              iconBg: _kEmerald,
              title: context.l10n.levels,
              left: '$cleared / $_phaseLevels',
              right: '${(cleared * 100 / _phaseLevels).floor()}%',
              progress: cleared / _phaseLevels,
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Daily Challenge Card
        Expanded(
          child: data.dailyUnlocked
              ? Pressable(
                  key: AppKeys.homeDaily,
                  onTap: onOpenDaily,
                  semanticLabel: context.l10n.dailyPuzzleSemantic(data.dailyModifier),
                  child: _GlassGamingCard(
                    icon: const ArtIcon(Art.star, size: 20),
                    iconBg: _kRoyalGold,
                    title: context.l10n.dailyPuzzle,
                    left: data.dailyCompleted
                        ? context.l10n.completedCheck
                        : (data.dailyModifier.isNotEmpty ? data.dailyModifier : context.l10n.todaysPuzzle),
                    right: data.dailyStreak > 0 ? '🔥 ${data.dailyStreak}' : '+100 🪙',
                    progress: data.dailyCompleted ? 1.0 : 0.0,
                    gold: true,
                    hasNotification: !data.dailyCompleted,
                  ),
                )
              : _GlassGamingCard(
                  icon: const LineIconView(LineIcon.lock, size: 20, color: _kGoldHighlight),
                  iconBg: const Color(0xFF5E430B),
                  title: context.l10n.dailyPuzzle,
                  left: data.nextLevel <= _dailyUnlockLevel ? context.l10n.unlocksAtL(_dailyUnlockLevel) : context.l10n.comingSoon,
                  right: '',
                  progress: 0,
                  gold: true,
                  dim: true,
                ),
        ),
      ],
    );
  }
}

/// Frosted Glass Gaming Card with Royal Gold Highlights
class _GlassGamingCard extends StatelessWidget {
  const _GlassGamingCard({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.left,
    required this.right,
    required this.progress,
    this.gold = false,
    this.dim = false,
    this.hasNotification = false,
  });

  final Widget icon;
  final Color iconBg;
  final String title;
  final String left;
  final String right;
  final double progress;
  final bool gold;
  final bool dim;
  final bool hasNotification;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dim ? 0.72 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xDD143C28),
              Color(0xEE0A2316),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: gold ? _kRoyalGold : const Color(0x66247A45),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              offset: Offset(0, 8),
              blurRadius: 16,
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kGoldHighlight.withValues(alpha: 0.6), width: 1),
                        boxShadow: const [
                          BoxShadow(color: Color(0x40000000), offset: Offset(0, 2), blurRadius: 4),
                        ],
                      ),
                      child: icon,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.fredoka(16, color: _kIvory, height: 1.1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        left,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.nunito(12, color: _kMintText),
                      ),
                    ),
                    Text(right, style: AppText.fredoka(12, color: gold ? _kGoldHighlight : _kIvory)),
                  ],
                ),
                const SizedBox(height: 6),
                _GoldProgressBar(value: progress, gold: gold),
              ],
            ),

            // Notification Pip
            if (hasNotification)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF5252),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0x80FF5252), blurRadius: 6),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Progress bar with Royal Gold gradient
class _GoldProgressBar extends StatelessWidget {
  const _GoldProgressBar({required this.value, this.gold = false});
  final double value;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 7,
        child: Stack(
          children: [
            const Positioned.fill(
              child: ColoredBox(color: Color(0x4D000000)),
            ),
            FractionallySizedBox(
              widthFactor: value.clamp(0.04, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gold
                        ? [_kGoldHighlight, _kRoyalGold, _kGoldLip]
                        : [_kEmeraldBright, _kEmerald],
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66FFFFFF), offset: Offset(0, 1), blurRadius: 2),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// IMPROVEMENT #8: Lucky Lily Wheel Floating Button
// =============================================================================

class _WheelButton extends StatelessWidget {
  const _WheelButton({required this.ready, required this.onTap});
  final bool ready;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Bob(
      period: const Duration(milliseconds: 2600),
      child: Pressable(
        key: AppKeys.homeWheel,
        onTap: onTap,
        semanticLabel: ready ? context.l10n.wheelFreeSpinSemantic : context.l10n.luckyLilyWheel,
        child: SizedBox(
          width: 66,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const RadialGradient(
                        colors: [Color(0xFF1B4E34), Color(0xFF0C2417)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kRoyalGold, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66000000), offset: Offset(0, 8), blurRadius: 18),
                        BoxShadow(color: Color(0x40D6A83F), offset: Offset(0, 2), blurRadius: 8),
                      ],
                    ),
                    child: const ArtIcon(Art.flower, size: 44),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: ready
                              ? const [Color(0xFFFF5252), Color(0xFFD32F2F)]
                              : const [_kEmeraldBright, _kEmerald],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white, width: 1),
                        boxShadow: const [
                          BoxShadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 4),
                        ],
                      ),
                      child: Text(
                        ready ? context.l10n.freeSpin : context.l10n.spin,
                        style: AppText.nunito(10, color: Colors.white, spacing: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
              if (ready)
                Positioned(
                  right: -2,
                  top: -4,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5252),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x99FF5252), blurRadius: 6),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// IMPROVEMENT #6: Bottom Navigation Bar (Deep Jungle & Glowing Active Indicator)
// =============================================================================

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.onShop,
    required this.onMap,
    required this.onSettings,
    this.onRanks,
  });

  final VoidCallback onShop;
  final VoidCallback onMap;
  final VoidCallback onSettings;
  final VoidCallback? onRanks;

  @override
  Widget build(BuildContext context) {
    Widget item(LineIcon icon, String label, VoidCallback? onTap, {bool active = false, Key? key}) => Expanded(
      child: Pressable(
        key: key,
        onTap: onTap ?? () {},
        semanticLabel: label,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? const Color(0x40247A45) : null,
                  borderRadius: BorderRadius.circular(16),
                  border: active ? Border.all(color: _kRoyalGold.withValues(alpha: 0.8), width: 1.5) : null,
                  boxShadow: active
                      ? const [
                          BoxShadow(color: Color(0x40D6A83F), blurRadius: 8, offset: Offset(0, 1)),
                        ]
                      : null,
                ),
                child: LineIconView(
                  icon,
                  size: 24,
                  color: active ? _kGoldHighlight : const Color(0xFF7EA18C),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: active
                      ? AppText.fredoka(11, color: _kIvory)
                      : AppText.nunito(11, color: const Color(0xFF7EA18C)),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0F2B1C),
            Color(0xFF07190F),
          ],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Color(0x66D6A83F), width: 1.5),
        ),
        boxShadow: [
          BoxShadow(color: Color(0x99000000), offset: Offset(0, -8), blurRadius: 24),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          height: 66,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                item(LineIcon.home, context.l10n.home, null, active: true),
                item(LineIcon.shop, context.l10n.shop, onShop, key: AppKeys.homeShop),
                if (onRanks != null) item(LineIcon.ranks, context.l10n.ranks, onRanks, key: AppKeys.homeRanks),
                item(LineIcon.map, context.l10n.map, onMap),
                item(LineIcon.settings, context.l10n.settings, onSettings),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Glow Pulse Animation for Play Button
// =============================================================================

class _GlowPulse extends StatefulWidget {
  const _GlowPulse({required this.child, required this.enabled});
  final Widget child;
  final bool enabled;

  @override
  State<_GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<_GlowPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context) || !widget.enabled) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) {
      final t = (_c.value / 0.6).clamp(0.0, 1.0);
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: _c.isAnimating
              ? [
                  BoxShadow(
                    color: _kEmeraldBright.withValues(alpha: 0.50 * (1 - t)),
                    spreadRadius: 12 * t,
                    blurRadius: 16 * t,
                  ),
                  BoxShadow(
                    color: _kRoyalGold.withValues(alpha: 0.35 * (1 - t)),
                    spreadRadius: 6 * t,
                    blurRadius: 10 * t,
                  ),
                ]
              : null,
        ),
        child: child,
      );
    },
  );
}
