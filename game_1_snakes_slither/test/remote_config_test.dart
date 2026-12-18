import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/services/remote_config.dart';
import 'package:snakes_slither/state/economy.dart';
import 'package:snakes_slither/state/rewards.dart';

void main() {
  tearDown(RemoteValues.reset);

  test('launch defaults match 04 §13', () {
    expect(Economy.singlePrice, {Booster.hint: 60, Booster.shield: 80, Booster.hammer: 100});
    expect(Economy.packPrice, {Booster.hint: 150, Booster.shield: 200, Booster.hammer: 250});
    expect(AttemptRules.refillCost, 120);
    expect(AttemptRules.maxRefillsPerAttempt, 2);
    expect([for (final t in LevelTag.values) Economy.clearCoins(t)], [15, 20, 30, 50]);
    expect(Economy.threeStarBonus, 20);
    expect([for (final l in [10, 110, 210, 310, 410]) Rewards.basketFor(l)!.coins], [150, 180, 210, 250, 300]);
    expect(Rewards.basketFor(500)!.coins, 1000);
    expect(Economy.dailyClearCoins, 100);
    expect(Economy.streakSaverCoins, 200);
    expect(RemoteValues.levelOverrides, isEmpty);
  });

  test('fetched values override defaults (strings from Firebase too)', () {
    RemoteValues.apply({
      'price_hint_1': '70',
      'heart_refill_price': 150,
      'gift_coins_tiers': '[100, 200, 300, 400, 500]',
      'levelOverrides': '42, 77, 9999, x',
    });
    expect(Economy.singlePrice[Booster.hint], 70);
    expect(AttemptRules.refillCost, 150);
    expect(Rewards.basketFor(210)!.coins, 300);
    expect(RemoteValues.levelOverrides, {42, 77});
  });

  test('bad values and unknown keys are ignored', () {
    RemoteValues.apply({
      'price_hint_1': 'abc',
      'price_shield_1': -5,
      'gift_coins_tiers': '[1, 2]',
      'not_a_key': 1,
    });
    expect(Economy.singlePrice[Booster.hint], 60);
    expect(Economy.singlePrice[Booster.shield], 80);
    expect(Rewards.basketFor(10)!.coins, 150);
  });
}
