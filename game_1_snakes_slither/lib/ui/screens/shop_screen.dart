// OWNER: UI agent. Canvas: Shop.dc.html (Boosters · Coins · Offers).
import 'package:flutter/material.dart';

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
                SizedBox(
                  height: 56,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        RoundButton(
                          size: 40,
                          label: context.l10n.back,
                          onTap: widget.onBack,
                          child: const LineIconView(LineIcon.back, size: 18),
                        ),
                        Expanded(
                          child: Text(context.l10n.shop, textAlign: TextAlign.center, style: AppText.fredoka(22)),
                        ),
                        CoinPill(coins: d.coins),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: _Tabs(value: _tab, onPick: (t) => setState(() => _tab = t)),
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
      CreamCard(
        key: AppKeys.shopFreeCoins,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFFFF3D6), borderRadius: BorderRadius.circular(14)),
              child: const LineIconView(LineIcon.video, size: 24, color: Color(0xFFD9822B)),
            ),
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
        child: CreamCard(
          key: AppKeys.coinPack(p.productId),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const ArtIcon(Art.coin, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.coinsCount(fmt(p.coins)), style: AppText.fredoka(19)),
                    if (p.badge != null)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                        decoration: BoxDecoration(
                          color: p.badge == 'Popular' ? AppColors.emerald : AppColors.gold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(switch (p.badge!) {
                          'Popular' => context.l10n.badgePopular,
                          'Best Value' => context.l10n.badgeBestValue,
                          final other => other,
                        }, style: AppText.nunito(11, color: Colors.white)),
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
        CreamCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(context.l10n.starterPack, style: AppText.fredoka(20))),
                  Text('⏱ ${st.timeLeft}', style: AppText.nunito(13, color: AppColors.hardRed)),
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
      CreamCard(
        key: AppKeys.vipOpen,
        padding: const EdgeInsets.all(14),
        child: Pressable(
          onTap: d.vipActive ? null : widget.onOpenVip,
          semanticLabel: context.l10n.vipNoAdsPass,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFF7E57C2), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.workspace_premium_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.vipNoAdsPass, style: AppText.fredoka(18)),
                    Text(
                      d.vipActive
                          ? context.l10n.vipActiveThanks
                          : context.l10n.vipBlurb,
                      style: AppText.nunito(12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (!d.vipActive && d.vipPrice != null)
                Text(context.l10n.perMonth(d.vipPrice!), style: AppText.fredoka(15, color: const Color(0xFF7E57C2))),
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

  Widget _unavailable(String what) => CreamCard(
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

class _Tabs extends StatelessWidget {
  const _Tabs({required this.value, required this.onPick});
  final _Tab value;
  final void Function(_Tab) onPick;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AppColors.track, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        for (final t in _Tab.values)
          Expanded(
            child: Semantics(
              selected: t == value,
              child: Pressable(
                key: switch (t) {
                  _Tab.coins => AppKeys.shopTabCoins,
                  _Tab.offers => AppKeys.shopTabOffers,
                  _Tab.boosters => null,
                },
                onTap: () => onPick(t),
                semanticLabel: switch (t) {
                  _Tab.boosters => context.l10n.tabBoosters,
                  _Tab.coins => context.l10n.tabCoins,
                  _Tab.offers => context.l10n.tabOffers,
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: t == value
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF1E9C5C), Color(0xFF0B6B3E)],
                          )
                        : null,
                    boxShadow: t == value
                        ? const [BoxShadow(color: Color(0x4D075B35), offset: Offset(0, 3), blurRadius: 8)]
                        : null,
                  ),
                  child: Text(switch (t) {
                    _Tab.boosters => context.l10n.tabBoosters,
                    _Tab.coins => context.l10n.tabCoins,
                    _Tab.offers => context.l10n.tabOffers,
                  }, style: AppText.fredoka(15, color: t == value ? Colors.white : const Color(0xFF4C6152))),
                ),
              ),
            ),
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
          : context.l10n.boosterForCoins(t.quantity, context.l10n.boosterName(t.booster), t.price),
      child: Opacity(
        opacity: t.locked ? .7 : 1,
        child: CreamCard(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
          child: Column(
            children: [
              ArtIcon(ArtIcon.booster(t.booster), size: 52, dim: t.locked),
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
                Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.track, borderRadius: BorderRadius.circular(12)),
                  child: Text(context.l10n.unlocksAtL(t.unlockLevel), style: AppText.nunito(11, color: AppColors.muted)),
                )
              else
                Container(
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: t.affordable ? kGreenButton : null,
                    color: t.affordable ? null : const Color(0xFFD9D2BC),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: t.affordable ? AppColors.lip : const Color(0xFFC2B996),
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const ArtIcon(Art.coin, size: 16),
                      const SizedBox(width: 5),
                      Text('${t.price}', style: AppText.fredoka(15, color: Colors.white)),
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
