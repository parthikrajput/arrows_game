// OWNER: UI agent. Canvas: Vip.dc.html, Starter.dc.html.
import 'package:flutter/material.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

const _vip = Color(0xFF7E57C2);

class VipScreen extends StatelessWidget {
  const VipScreen({
    super.key,
    required this.price,
    required this.active,
    required this.busy,
    required this.onSubscribe,
    required this.onRestore,
    required this.onBack,
    this.message,
  });

  /// Localised price ("₹20"); null while the store is unavailable.
  final String? price;
  final bool active;
  final bool busy;
  final VoidCallback onSubscribe;
  final VoidCallback onRestore;
  final VoidCallback onBack;
  final String? message;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: AppKeys.vipScreen,
    body: CreamBackground(
      leaves: false,
      child: SafeArea(
        child: CenteredColumn(
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      RoundButton(size: 40, label: context.l10n.back, onTap: onBack, child: const LineIconView(LineIcon.back, size: 18)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF9575CD), _vip],
                          ),
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: const [BoxShadow(color: Color(0x557E57C2), offset: Offset(0, 8), blurRadius: 18)],
                        ),
                        child: const _VipCrownIcon(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(context.l10n.vipNoAdsPass, textAlign: TextAlign.center, style: AppText.fredoka(28)),
                    Text(
                      context.l10n.vipTagline,
                      textAlign: TextAlign.center,
                      style: AppText.nunito(15, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    CreamCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Column(
                        children: [
                          for (final p in [
                            context.l10n.noBannerAds,
                            context.l10n.noInterstitials,
                            context.l10n.rewardedOptional,
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  const _CheckCircleIcon(),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(p, style: AppText.nunito(15))),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (price != null)
                      Text(
                        context.l10n.perMonth(
                          price!.replaceFirst(RegExp(r'\s*/\s*(mo|month)\s*$', caseSensitive: false), ''),
                        ),
                        textAlign: TextAlign.center,
                        style: AppText.fredoka(26, color: _vip),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.vipRenewal,
                      textAlign: TextAlign.center,
                      style: AppText.nunito(13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      key: AppKeys.vipSubscribe,
                      label: active ? context.l10n.vipActive : (price == null ? context.l10n.storeUnavailable : context.l10n.subscribe),
                      onTap: active || price == null || busy ? null : onSubscribe,
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 8),
                      Text(message!, textAlign: TextAlign.center, style: AppText.nunito(13, color: AppColors.muted)),
                    ],
                    TextButton(
                      onPressed: onRestore,
                      child: Text(context.l10n.restoreTermsPrivacy, style: AppText.nunito(13, color: AppColors.muted)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One-time Starter Pack offer, shown once after Level 15.
class StarterPackPopup extends StatelessWidget {
  const StarterPackPopup({super.key, required this.data, required this.onBuy, required this.onClose});
  final StarterOfferData data;
  final VoidCallback onBuy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => PopupCard(
    key: AppKeys.starterPopup,
    badge: context.l10n.starterBadge(data.timeLeft),
    children: [
      Text(context.l10n.starterPack, style: AppText.fredoka(28)),
      Text(context.l10n.starterTagline, textAlign: TextAlign.center, style: AppText.nunito(15, color: AppColors.muted)),
      const SizedBox(height: 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ArtIcon(Art.coin, size: 34),
          const SizedBox(width: 6),
          Text(context.l10n.coinsCount(fmt(data.coins)), style: AppText.fredoka(24)),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final e in data.boosters.entries) ...[
            ArtIcon(ArtIcon.booster(e.key), size: 32),
            Text(' ×${e.value}', style: AppText.fredoka(18)),
            const SizedBox(width: 12),
          ],
        ],
      ),
      const SizedBox(height: 16),
      GameButton(key: AppKeys.starterPopupBuy, label: data.price, onTap: onBuy),
      TextButton(
        key: AppKeys.starterPopupNo,
        onPressed: onClose,
        child: Text(context.l10n.noThanks, style: AppText.nunito(14, color: AppColors.muted)),
      ),
      Text(
        context.l10n.starterAlsoInShop,
        textAlign: TextAlign.center,
        style: AppText.nunito(12, color: AppColors.muted),
      ),
    ],
  );
}

class _VipCrownIcon extends StatelessWidget {
  const _VipCrownIcon();
  @override
  Widget build(BuildContext context) => SizedBox(width: 46, height: 46, child: CustomPaint(painter: _VipCrownPainter()));
}

class _VipCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final crown = Path()
      ..moveTo(w * 0.14, h * 0.72)
      ..lineTo(w * 0.10, h * 0.34)
      ..lineTo(w * 0.32, h * 0.50)
      ..lineTo(w * 0.50, h * 0.22)
      ..lineTo(w * 0.68, h * 0.50)
      ..lineTo(w * 0.90, h * 0.34)
      ..lineTo(w * 0.86, h * 0.72)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFFFE082));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.74, w * 0.72, h * 0.10), const Radius.circular(3)),
      Paint()..color = Colors.white,
    );
    for (final pt in [Offset(w * 0.10, h * 0.31), Offset(w * 0.50, h * 0.19), Offset(w * 0.90, h * 0.31)]) {
      canvas.drawCircle(pt, 3.2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_VipCrownPainter o) => false;
}

class _CheckCircleIcon extends StatelessWidget {
  const _CheckCircleIcon();
  @override
  Widget build(BuildContext context) => SizedBox(width: 22, height: 22, child: CustomPaint(painter: _CheckCirclePainter()));
}

class _CheckCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, size.width / 2, Paint()..color = AppColors.emerald);
    final tick = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.34);
    canvas.drawPath(
      tick,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckCirclePainter o) => false;
}
