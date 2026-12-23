// OWNER: UI agent. Canvas: Tutorial.dc.html (FTUE tip), Intro.dc.html
// (mechanic intro card), Tortoise.dc.html (Grandpa Tortoise).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../board/board_art.dart';
import '../board/mechanic_art.dart';
import '../l10n.dart';

final _card = BoxDecoration(
  gradient: kCard,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: AppColors.gold, width: 2),
  boxShadow: AppShadows.popup,
);

/// Grandpa Tortoise bubble at the bottom of the board. It never covers the
/// board, so the player can do the step it describes.
class TutorialTip extends StatelessWidget {
  const TutorialTip({super.key, required this.data, required this.onGotIt});
  final TutorialTipData data;
  final VoidCallback onGotIt;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 136),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: PopIn(
            child: Container(
              key: AppKeys.tutorialTip,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: _card,
              child: Material(
                type: MaterialType.transparency,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ArtIcon(Art.tortoise, size: 56),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.l10n.grandpaLevel(data.level),
                            style: AppText.nunito(11, color: AppColors.emerald, spacing: .5),
                          ),
                          const SizedBox(height: 2),
                          Text(context.l10n.tip(data.id)?.$1 ?? data.title, style: AppText.fredoka(19, height: 1.15)),
                          const SizedBox(height: 4),
                          Text(
                            context.l10n.tip(data.id)?.$2 ?? data.body,
                            style: AppText.nunito(14, color: AppColors.ink),
                          ),
                          if (data.showGotIt) ...[
                            const SizedBox(height: 10),
                            GameButton(
                              key: AppKeys.tutorialGotIt,
                              label: context.l10n.gotIt,
                              height: 44,
                              onTap: onGotIt,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// "NEW!" card before the level that introduces a mechanic.
class MechanicIntroCard extends StatelessWidget {
  const MechanicIntroCard({super.key, required this.data, required this.onGotIt, this.fromGuide = false});
  final MechanicIntroData data;
  final VoidCallback onGotIt;

  /// Opened again from Settings › Jungle Guide.
  final bool fromGuide;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: PopIn(
          child: Container(
            key: AppKeys.introCard,
            padding: const EdgeInsets.all(20),
            decoration: _card,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const ArtIcon(Art.tortoise, size: 64),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 22,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.emerald,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                fromGuide
                                    ? context.l10n.guideLevel(data.level)
                                    : context.l10n.newLevelBadge(data.level),
                                style: AppText.nunito(11, color: Colors.white, spacing: .5),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.mechanic(data.type)?.$1 ?? data.name,
                              style: AppText.fredoka(26, height: 1.1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '"${context.l10n.mechanic(data.type)?.$2 ?? data.rule}"',
                    style: AppText.nunito(16, color: AppColors.ink, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  _IntroLoop(type: data.type),
                  if (data.heartNote != null) ...[
                    const SizedBox(height: 8),
                    Text(context.l10n.heartNote(data.heartNote)!, style: AppText.nunito(14, color: AppColors.inkMuted)),
                  ],
                  const SizedBox(height: 14),
                  GameButton(key: AppKeys.introGotIt, label: context.l10n.gotIt, onTap: onGotIt),
                  if (!fromGuide) ...[
                    const SizedBox(height: 8),
                    Text(context.l10n.seeAgainGuide, style: AppText.nunito(12, color: AppColors.inkMuted)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Three-frame loop: snake waits, meets the mechanic, slithers out. Frozen
/// on the middle frame when the player asks for less motion.
class _IntroLoop extends StatefulWidget {
  const _IntroLoop({required this.type});
  final String type;
  @override
  State<_IntroLoop> createState() => _IntroLoopState();
}

class _IntroLoopState extends State<_IntroLoop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.value = .5;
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: AppColors.wellSoft, borderRadius: BorderRadius.circular(18)),
    child: Column(
      children: [
        SizedBox(
          height: 96,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              size: const Size(double.infinity, 96),
              painter: _LoopPainter(_c.value, widget.type, BoardArt.ready.value),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final frame = (_c.value * 3).floor().clamp(0, 2);
            return Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == frame ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == frame ? AppColors.emerald : AppColors.sageTop,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}

class _LoopPainter extends CustomPainter {
  _LoopPainter(this.t, this.type, this.art);
  final double t;
  final String type;
  final BoardArt? art;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.height / 1.5, size.width / 6.4);
    final origin = Offset((size.width - cell * 6) / 2, (size.height - cell) / 2);
    final joint = Paint()
      ..color = AppColors.tileJoint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var x = 0; x < 6; x++) {
      final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx + x * cell, origin.dy, cell, cell).deflate(1),
        const Radius.circular(4),
      );
      canvas.drawRRect(tile, Paint()..color = x.isEven ? AppColors.tile : const Color(0xFFD1C7B1));
      canvas.drawRRect(tile, joint);
    }
    final a = art;
    if (a == null) return;
    // The obstacle waits on cell 5, then lets the snake pass.
    paintIntroSprite(canvas, a, type, origin + Offset(4.5 * cell, cell / 2), cell, t < 2 / 3 ? 1 : .3);
    final travel = t < 1 / 3 ? 0.0 : (t < 2 / 3 ? .75 : .75 + (t - 2 / 3) * 3 * 5.6);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(origin.dx, origin.dy - cell, cell * 6, cell * 3));
    paintIntroSnake(canvas, origin + Offset((1.5 + travel) * cell, cell / 2), cell);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoopPainter o) => o.t != t || o.art != art || o.type != type;
}
