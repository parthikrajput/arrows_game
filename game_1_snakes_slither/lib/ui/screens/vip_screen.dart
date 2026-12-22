// OWNER: UI agent. Canvas: Vip.dc.html, Starter.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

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
              ScreenHeader(title: context.l10n.vipNoAdsPass, onBack: onBack),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    Image.asset(
                      'assets/images/hero/vip.webp',
                      height: 250,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      filterQuality: FilterQuality.medium,
                    ),
                    const SizedBox(height: 10),
                    Text(context.l10n.vipTagline, textAlign: TextAlign.center, style: AppText.ui(16)),
                    const SizedBox(height: 14),
                    GoldEdge(
                      fill: kVip,
                      radius: 18,
                      innerLine: .5,
                      shadow: AppShadows.card,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                        child: Column(
                          children: [
                            for (final p in [
                              context.l10n.noBannerAds,
                              context.l10n.noInterstitials,
                              context.l10n.rewardedOptional,
                            ])
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 7),
                                child: Row(
                                  children: [
                                    const _CheckCircleIcon(),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(p, style: AppText.ui(16, color: AppColors.creamText)),
                                    ),
                                  ],
                                ),
                              ),
                            if (price != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                context.l10n.perMonth(
                                  price!.replaceFirst(RegExp(r'\s*/\s*(mo|month)\s*$', caseSensitive: false), ''),
                                ),
                                textAlign: TextAlign.center,
                                style: AppText.serif(27, color: AppColors.goldOnGreen),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.l10n.vipRenewal,
                      textAlign: TextAlign.center,
                      style: AppText.ui(13, color: AppColors.inkMuted),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      key: AppKeys.vipSubscribe,
                      label: active
                          ? context.l10n.vipActive
                          : (price == null ? context.l10n.storeUnavailable : context.l10n.subscribe),
                      onTap: active || price == null || busy ? null : onSubscribe,
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        message!,
                        textAlign: TextAlign.center,
                        style: AppText.nunito(13, color: AppColors.muted),
                      ),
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
      InkHeading(context.l10n.starterPack),
      const SizedBox(height: 4),
      const Flourish(),
      const SizedBox(height: 8),
      Text(
        context.l10n.starterTagline,
        textAlign: TextAlign.center,
        style: AppText.nunito(15, color: AppColors.muted),
      ),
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

class _CheckCircleIcon extends StatelessWidget {
  const _CheckCircleIcon();
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 22, height: 22, child: CustomPaint(painter: _CheckCirclePainter()));
}

class _CheckCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, size.width / 2, Paint()..shader = kGoldButton.createShader(Offset.zero & size));
    final tick = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.34);
    canvas.drawPath(
      tick,
      Paint()
        ..color = AppColors.brownOnGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckCirclePainter o) => false;
}
