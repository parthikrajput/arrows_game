import 'package:puzzle_core/puzzle_core.dart' show LogCodes;
import 'package:url_launcher/url_launcher.dart';

import '../logging/app_logger.dart';

/// Opens this game's page in Google Play (the Play app first, the web page
/// if the Play app is missing).
class StoreLink {
  StoreLink._();

  static const packageName = 'com.snakesslither.snakes_slither';

  static Future<bool> openListing() async {
    for (final url in [
      Uri.parse('market://details?id=$packageName'),
      Uri.parse('https://play.google.com/store/apps/details?id=$packageName'),
    ]) {
      try {
        if (await launchUrl(url, mode: LaunchMode.externalApplication)) return true;
      } catch (_) {}
    }
    AppLogger.instance.warn('update', LogCodes.storeLinkFailure, 'could not open the Play Store page');
    return false;
  }
}
