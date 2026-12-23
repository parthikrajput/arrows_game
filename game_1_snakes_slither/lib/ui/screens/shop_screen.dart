// OWNER: UI agent. Canvas: Shop.dc.html (Boosters · Coins · Offers).
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.data,
    required this.onBuy,
    required this.onFreeCoins,
    required this.onBack,
    this.onBuyProduct,
    this.onRestore,
    this.onOpenVip,
  });

  final ShopData data;

  /// Store purchase by product id (coin packs, Starter Pack).
  final void Function(String productId)? onBuyProduct;
  final VoidCallback? onRestore;
  final VoidCallback? onOpenVip;

  /// Logic re-checks lock and coins; show a confirm step before calling if you like.
  final void Function(ShopTileData tile) onBuy;
  final VoidCallback onFreeCoins;
  final VoidCallback onBack;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

enum _Tab { boosters, coins, offers }

class _ShopScreenState extends State<ShopScreen> {
  _Tab _tab = _Tab.boosters;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Scaffold(
      key: AppKeys.shopScreen,
      body: CreamBackground(
        leaves: false,
        child: SafeArea(
          child: CenteredColumn(
            child: Column(
              children: [
                ScreenHeader(
                  title: context.l10n.shop,
                  onBack: widget.onBack,
                  trailing: CoinPill(coins: d.coins),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SegmentTabs<_Tab>(
                    items: [
                      (_Tab.boosters, const Key('shop_tab_boosters'), context.l10n.tabBoosters),
                      (_Tab.coins, AppKeys.shopTabCoins, context.l10n.tabCoins),
                      (_Tab.offers, AppKeys.shopTabOffers, context.l10n.tabOffers),
                    ],
                    value: _tab,
                    onPick: (t) => setState(() => _tab = t),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: switch (_tab) {
                      _Tab.boosters => _boosters(d),
                      _Tab.coins => d.storeAvailable ? _coins(d) : [_unavailable(context.l10n.coinPacks), _footer()],
                      _Tab.offers =>
                        d.storeAvailable ? _offers(d) : [_unavailable(context.l10n.starterAndVip), _footer()],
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

  List<Widget> _boosters(ShopData d) {
    final freeOk = d.freeCoinsLeft > 0 && d.adAvailable && !d.busy;
    return [
      LayoutBuilder(
        builder: (_, box) {
          final w = (box.maxWidth - 20) / 3;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final t in d.tiles)
                SizedBox(
                  width: w,
                  child: _Tile(tile: t, onTap: () => widget.onBuy(t)),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 14),
      StoneCard(
        key: AppKeys.shopFreeCoins,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const ArtIcon(Art.coins, size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.freeCoins(d.freeCoinsAmount), style: AppText.fredoka(17)),
                  Text(
                    !d.adAvailable ? context.l10n.adUnavailable : context.l10n.watchAdLeftToday(d.freeCoinsLeft),
                    style: AppText.nunito(12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 86,
              child: GameButton(
                label: context.l10n.watch,
                height: 36,
                fontSize: 15,
                shine: false,
                onTap: freeOk ? widget.onFreeCoins : null,
              ),
            ),
          ],
        ),
      ),
      _footer(),
    ];
  }

  Widget _footer() => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Center(
      child: TextButton(
        key: AppKeys.shopRestore,
        onPressed: widget.onRestore,
        child: Text(context.l10n.shopFooter, style: AppText.nunito(12, color: AppColors.muted)),
      ),
    ),
  );

  List<Widget> _coins(ShopData d) => [
    for (final p in d.coinPacks)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: StoneCard(
          key: AppKeys.coinPack(p.productId),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const ArtIcon(Art.coins, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.coinsCount(fmt(p.coins)), style: AppText.fredoka(19)),
                    if (p.badge != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Ribbon(switch (p.badge!) {
                          'Popular' => context.l10n.badgePopular,
                          'Best Value' => context.l10n.badgeBestValue,
                          final other => other,
                        }, fontSize: 12),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 92,
                child: GameButton(
                  label: p.price,
                  height: 40,
                  fontSize: 16,
                  shine: false,
                  onTap: d.purchaseBusy == null ? () => widget.onBuyProduct?.call(p.productId) : null,
                ),
              ),
            ],
          ),
        ),
      ),
    if (d.message != null)
      Text(
        d.message!,
        textAlign: TextAlign.center,
        style: AppText.nunito(13, color: AppColors.muted),
      ),
    _footer(),
  ];

  List<Widget> _offers(ShopData d) {
    final st = d.starter;
    return [
      if (st != null)
        StoneCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(context.l10n.starterPack, style: AppText.fredoka(20))),
                  Text(st.timeLeft, style: AppText.ui(14, weight: 700, color: AppColors.hardText)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _chip(const ArtIcon(Art.coin, size: 18), context.l10n.coinsCount(fmt(st.coins))),
                  for (final e in st.boosters.entries) _chip(ArtIcon(ArtIcon.booster(e.key), size: 18), '×${e.value}'),
                ],
              ),
              const SizedBox(height: 10),
              GameButton(
                key: AppKeys.starterBuy,
                label: st.price,
                height: 46,
                onTap: d.purchaseBusy == null ? () => widget.onBuyProduct?.call(st.productId) : null,
              ),
            ],
          ),
        ),
      if (st != null) const SizedBox(height: 12),
      StoneCard(
        key: AppKeys.vipOpen,
        padding: const EdgeInsets.all(14),
        child: Pressable(
          onTap: d.vipActive ? null : widget.onOpenVip,
          semanticLabel: context.l10n.vipNoAdsPass,
          child: Row(
            children: [
              const ArtIcon(Art.crown, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.vipNoAdsPass, style: AppText.fredoka(18)),
                    Text(
                      d.vipActive ? context.l10n.vipActiveThanks : context.l10n.vipBlurb,
                      style: AppText.nunito(12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (!d.vipActive && d.vipPrice != null)
                Text(context.l10n.perMonth(d.vipPrice!), style: AppText.fredoka(15, color: AppColors.bronze)),
            ],
          ),
        ),
      ),
      if (d.message != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            d.message!,
            textAlign: TextAlign.center,
            style: AppText.nunito(13, color: AppColors.muted),
          ),
        ),
      _footer(),
    ];
  }

  Widget _chip(Widget icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: AppColors.leafWash, borderRadius: BorderRadius.circular(10)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 4),
        Text(text, style: AppText.fredoka(14)),
      ],
    ),
  );

  Widget _unavailable(String what) => StoneCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        const ArtIcon(Art.coin, size: 48),
        const SizedBox(height: 10),
        Text(context.l10n.storeUnavailable, style: AppText.fredoka(20)),
        const SizedBox(height: 4),
        Text(
          context.l10n.storeReadyLater(what),
          textAlign: TextAlign.center,
          style: AppText.nunito(14, weight: 700, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.tile, required this.onTap});
  final ShopTileData tile;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = tile;
    final can = !t.locked && t.affordable;
    return Pressable(
      key: AppKeys.shopTile(t.booster.name, t.quantity),
      onTap: can ? onTap : null,
      semanticLabel: t.locked
          ? context.l10n.boosterUnlocksAt(context.l10n.boosterName(t.booster), t.unlockLevel)
          : context.l10n.boosterForCoins(context.l10n.boosterName(t.booster), t.price, t.quantity),
      child: Opacity(
        opacity: t.locked ? .7 : 1,
        child: StoneCard(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
          child: Column(
            children: [
              ArtIcon(ArtIcon.booster(t.booster), size: 62, dim: t.locked),
              const SizedBox(height: 4),
              Text(
                context.l10n.boosterName(t.booster),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: AppText.fredoka(14, height: 1.1),
              ),
              Text('× ${t.quantity}', style: AppText.nunito(12, color: AppColors.muted)),
              const SizedBox(height: 6),
              if (t.locked)
                RewardWell(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      context.l10n.unlocksAtL(t.unlockLevel),
                      style: AppText.ui(12, color: AppColors.inkMuted),
                    ),
                  ),
                )
              else
                Opacity(
                  opacity: t.affordable ? 1 : .5,
                  child: SizedBox(
                    height: 38,
                    width: double.infinity,
                    child: GoldEdge(
                      fill: kGoldButton,
                      radius: 19,
                      highlight: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const ArtIcon(Art.coin, size: 21),
                          const SizedBox(width: 5),
                          Text('${t.price}', style: AppText.ui(16, weight: 700, color: AppColors.brownOnGold)),
                        ],
                      ),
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
