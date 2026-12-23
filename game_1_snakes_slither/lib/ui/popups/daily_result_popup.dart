// OWNER: UI agent. Canvas: DailyResult.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class DailyResultPopup extends StatelessWidget {
  const DailyResultPopup({super.key, required this.data, required this.onCollect});

  final DailyResultData data;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    return PopupScrim(
      child: PopupCard(
        key: AppKeys.dailyResultPopup,
        badge: data.dayTitle.isNotEmpty ? data.dayTitle : context.l10n.dailyCleared,
        hero: const PipOnStone(PipPose.happy, width: 160, sparkles: false),
        children: [
          const SizedBox(height: 12),
          Text(
            context.l10n.dailyClearedTitle,
            style: AppText.fredoka(26, color: AppColors.textPrimary, height: 1.15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          Ribbon(
            data.stampedDate.isNotEmpty ? context.l10n.stampedOn(data.stampedDate) : context.l10n.stamped,
            fontSize: 14,
          ),
          const SizedBox(height: 20),

          // Stars & moves
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ArtIcon(i <= data.stars ? Art.star : Art.starEmpty, size: 32),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.movesPar(data.moves, data.parMoves),
            style: AppText.nunito(13, color: AppColors.muted, weight: 800),
          ),
          const SizedBox(height: 16),

          // Rewards breakdown Card
          CreamCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(context.l10n.dailyClear, style: AppText.nunito(15, weight: 800))),
                    Text(context.l10n.plusCoins(data.clearCoins), style: AppText.fredoka(16, color: AppColors.emerald)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const ArtIcon(Art.flame, size: 24),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              context.l10n.streakDayN(data.streakDay),
                              style: AppText.nunito(15, weight: 800),
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      context.l10n.plusCoins(data.streakCoins),
                      style: AppText.fredoka(16, color: AppColors.emerald),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 7-day mini progress bar
                Row(
                  children: [
                    for (var i = 1; i <= 7; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: i == data.streakDay
                                ? AppColors.goldMid
                                : i < data.streakDay
                                ? AppColors.emerald
                                : AppColors.well,
                          ),
                          child: Text(
                            'D$i',
                            style: AppText.fredoka(
                              11,
                              color: i == data.streakDay
                                  ? AppColors.brownOnGold
                                  : i < data.streakDay
                                  ? AppColors.creamText
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (data.tomorrowRewardText.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(data.tomorrowRewardText, style: AppText.nunito(12, color: AppColors.muted, weight: 700)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Collect Button
          GameButton(key: AppKeys.dailyResultCollect, label: context.l10n.collect, onTap: onCollect),
          if (data.nextDailyTimeLeft.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.nextDailyIn(data.nextDailyTimeLeft),
              style: AppText.nunito(12, color: AppColors.muted, weight: 700),
            ),
          ],
        ],
      ),
    );
  }
}
