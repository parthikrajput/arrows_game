// OWNER: UI agent. Design tokens of the "Light Moss and Natural Stone" look.
// Source: specs/ui/design-system-moss-stone.md. Keep names stable once used.
import 'package:material_ui/material_ui.dart';

import '../../contracts/view_models.dart';

class AppColors {
  const AppColors._();

  // Surfaces.
  static const paper = Color(0xFFF3F1E9);
  static const cardTop = Color(0xFFF8F5EA);
  static const cardBottom = Color(0xFFF2EEDF);
  static const popupWash = Color(0x99FAF8F0);
  static const well = Color(0xFFE3DCC8);
  static const wellTop = Color(0xFFDDD5BC);
  static const wellBottom = Color(0xFFE9E2CD);
  static const wellSoft = Color(0x8CD6CDB4);
  static const tableDim = Color(0xFFCFC9B6);
  static const divider = Color(0x6BA09674);
  static const innerLine = Color(0x80B0863E);

  // Text.
  static const ink = Color(0xFF4B4726);
  static const inkStrong = Color(0xFF2C2A18);
  static const inkMuted = Color(0xFF6E683F);
  static const bronze = Color(0xFF85601F);
  static const link = Color(0xFF7A5A1F);
  static const creamText = Color(0xFFFFF9E8);
  static const goldOnGreen = Color(0xFFFBE9BC);
  static const brownOnGold = Color(0xFF54380C);
  static const dangerText = Color(0xFFA3230F);
  static const hardText = Color(0xFF8A3F08);

  // Green.
  static const emeraldTop = Color(0xFF1F8050);
  static const emerald = Color(0xFF0D5634);
  static const emeraldDeep = Color(0xFF0B4A2C);
  static const emeraldGlow = Color(0xFF37A067);
  static const emeraldSmallTop = Color(0xFF17693F);
  static const vipTop = Color(0xFF24694A);
  static const vipMid = Color(0xFF164531);
  static const vipBottom = Color(0xFF0F3324);
  static const countBadge = Color(0xFF3E6B4B);
  static const doneTop = Color(0xFF4F7F55);
  static const doneBottom = Color(0xFF35603D);

  // Sage. The text pair is darker, so cream text passes contrast.
  static const sageTop = Color(0xFFA9BDA9);
  static const sageBottom = Color(0xFF7E9983);
  static const sageTextTop = Color(0xFF5C7861);
  static const sageTextBottom = Color(0xFF4C6753);
  static const sageLightTop = Color(0xFFC9D6C4);
  static const sageLightBottom = Color(0xFFA9BDA6);

  // Gold.
  static const goldHi = Color(0xFFF7E3AC);
  static const gold = Color(0xFFC9973F);
  static const goldMid = Color(0xFFF0D48C);
  static const goldLo = Color(0xFFA87428);
  static const goldEdge = Color(0xFF70490F);
  static const iconGold = Color(0xFFF0D595);

  // Signals.
  static const heart = Color(0xFFB3122A);
  static const hardGlow = Color(0xFFE39A2E);
  static const hardTag = Color(0xFFA84A08);
  static const currentGlow = Color(0xA63CC86E);
  static const hintGlow = Color(0xFFFFCD5A);
  static const previewClear = Color(0xFF1F6B3C);
  static const previewBlocked = Color(0xFFB3261E);
  static const danger = previewBlocked;
  static const dotTop = Color(0xFFFF6A5C);
  static const dotBottom = Color(0xFFC71A1A);
  static const scrim = Color(0x730F1A0E);

  // Board.
  static const tile = Color(0xFFC6BBA4);
  static const tileJoint = Color(0xFF8D8168);
  static const rushTile = Color(0xFFCDB67C);
  static const blockStone = Color(0xFF8B948A);

  // Older names, kept with the new values while screens move over (spec §11).
  static const forest = emeraldDeep;
  static const emeraldLight = emeraldTop;
  static const lip = emeraldDeep;
  static const leaf = sageBottom;
  static const leafWash = Color(0xFFE3EAD2);
  static const goldLight = goldMid;
  static const goldLip = goldLo;
  static const goldText = brownOnGold;
  static const goldWash = Color(0xFFF6EDD3);
  static const cream = paper;
  static const creamDeep = Color(0xFFE9E2CE);
  static const card = cardTop;
  static const cardBorder = Color(0xFFD9BE84);
  static const secondary = Color(0xFFF3EDDC);
  static const secondaryBorder = Color(0xFFD9BE84);
  static const secondaryLip = Color(0xFFCBB98E);
  static const track = wellTop;
  static const text = ink;
  static const muted = inkMuted;
  static const navIdle = inkMuted;
  static const red = hardTag;
  static const redLip = Color(0xFF6E2F05);
  static const hardRed = hardTag;
  static const hudPill = sageTextBottom;
  static const grass = paper;
  static const bgSage = paper;
  static const bgCream = paper;
  static const surface = cardTop;
  static const surfaceAlt = well;
  static const primary = emerald;
  static const primaryLight = emeraldGlow;
  static const onPrimary = goldOnGreen;
  static const coinGold = gold;
  static const coinGoldDark = goldLo;
  static const textPrimary = ink;
  static const textSecondary = inkMuted;
  static const textDisabled = Color(0xFF8F8770);
  static const vipPurple = vipTop;

  static Color snake(SnakeColor c) => snakePalette(c).body;

  static SnakePalette snakePalette(SnakeColor c) => switch (c) {
    SnakeColor.red => const SnakePalette(Color(0xFFD02A22), Color(0xFF5A0808), Color(0xFFF0745A)),
    SnakeColor.green => const SnakePalette(Color(0xFF58A334), Color(0xFF1C4A12), Color(0xFFD3DC74)),
    SnakeColor.blue => const SnakePalette(Color(0xFF3385CC), Color(0xFF0D3766), Color(0xFF9ED2F2)),
    SnakeColor.yellow => const SnakePalette(Color(0xFFEEB636), Color(0xFF8A4D0C), Color(0xFFFFE89A)),
    SnakeColor.purple => const SnakePalette(Color(0xFF7440B0), Color(0xFF2C1152), Color(0xFFB795E6)),
    SnakeColor.orange => const SnakePalette(Color(0xFFEA7424), Color(0xFF7D2805), Color(0xFFFFC07C)),
    SnakeColor.pink => const SnakePalette(Color(0xFFD04A7E), Color(0xFF64103A), Color(0xFFF7AAC6)),
    SnakeColor.teal => const SnakePalette(Color(0xFF169488), Color(0xFF06443F), Color(0xFF8ADFD0)),
  };
}

/// Body, outline and highlight colour of a snake. Its pattern is part of the
/// skin picture (assets/images/board/skin_*.webp).
class SnakePalette {
  const SnakePalette(this.body, this.dark, this.light);
  final Color body;
  final Color dark;
  final Color light;
}

class AppMotion {
  const AppMotion._();
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 250);
  static const bonk = Duration(milliseconds: 380);
  static const bonkBurrow = Duration(milliseconds: 800);
  static const popupIn = Duration(milliseconds: 300);
  static const locked = Duration(milliseconds: 200);
  static const press = Duration(milliseconds: 140);

  /// Move duration grows with distance:
  /// - Normal / slide: 300 + 38 ms/cell (380–720 ms)
  /// - Through a burrow: 480 + 70 ms/cell (900–1,400 ms)
  /// - Golden Slither Rush: 250–450 ms
  static Duration exitFor(int cellsTravelled, {bool burrow = false, bool golden = false}) {
    if (golden) {
      return Duration(milliseconds: (250 + cellsTravelled * 25).clamp(250, 450));
    }
    if (burrow) {
      return Duration(milliseconds: (480 + cellsTravelled * 70).clamp(900, 1400));
    }
    return Duration(milliseconds: (300 + cellsTravelled * 38).clamp(380, 720));
  }

  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Source Serif 4 for headings, Roboto for everything else. Gujarati and
/// Devanagari glyphs come from the matching Noto fonts. All are bundled.
class AppText {
  const AppText._();
  static const serifFont = 'SourceSerif4';
  static const uiFont = 'Roboto';
  static const _serifIndic = ['NotoSerifGujarati', 'NotoSerifDevanagari'];
  static const _uiIndic = ['NotoSansGujarati', 'NotoSansDevanagari'];

  static TextStyle serif(double size, {Color color = AppColors.ink, double? height}) => TextStyle(
    fontFamily: serifFont,
    fontFamilyFallback: _serifIndic,
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: color,
    height: height ?? 1.2,
    decoration: TextDecoration.none,
  );

  /// [weight] 600 and more is bold (700), everything else medium (500).
  static TextStyle ui(
    double size, {
    double weight = 500,
    Color color = AppColors.ink,
    double? height,
    double? spacing,
  }) => TextStyle(
    fontFamily: uiFont,
    fontFamilyFallback: _uiIndic,
    fontSize: size,
    fontWeight: weight >= 600 ? FontWeight.w700 : FontWeight.w500,
    color: color,
    height: height,
    letterSpacing: spacing,
    decoration: TextDecoration.none,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Older names, now in the new fonts.
  static TextStyle fredoka(double size, {double weight = 700, Color color = AppColors.ink, double? height}) =>
      ui(size, weight: weight, color: color, height: height);
  static TextStyle nunito(
    double size, {
    double weight = 500,
    Color color = AppColors.ink,
    double? height,
    double? spacing,
  }) => ui(size, weight: weight >= 900 ? 700 : 500, color: color, height: height, spacing: spacing);
}

class AppShadows {
  const AppShadows._();
  static const soft = [BoxShadow(color: Color(0x52544622), offset: Offset(0, 3), blurRadius: 8)];
  static const card = [BoxShadow(color: Color(0x42544420), offset: Offset(0, 5), blurRadius: 14)];
  static const button = [BoxShadow(color: Color(0x66463A1A), offset: Offset(0, 6), blurRadius: 14)];
  static const goldButton = [BoxShadow(color: Color(0x5C5A4014), offset: Offset(0, 5), blurRadius: 11)];
  static const popup = [BoxShadow(color: Color(0x6B3C3014), offset: Offset(0, 14), blurRadius: 34)];
  static const board = [BoxShadow(color: Color(0x5C544420), offset: Offset(0, 9), blurRadius: 18)];
  static const hardGlow = [
    BoxShadow(color: Color(0x66EC9628), blurRadius: 46, spreadRadius: 12),
    BoxShadow(color: Color(0xBFF0A032), blurRadius: 20, spreadRadius: 5),
    BoxShadow(color: AppColors.hardGlow, spreadRadius: 2),
  ];
  static const chip = soft;
  static const hud = soft;
}

LinearGradient _down(List<Color> c, [List<double>? s]) =>
    LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c, stops: s);

const kGoldLine = LinearGradient(
  begin: Alignment(-.17, -1),
  end: Alignment(.17, 1),
  colors: [AppColors.goldHi, AppColors.gold, AppColors.goldMid, AppColors.goldLo],
  stops: [0, .38, .62, 1],
);
const kGreenButton = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [AppColors.emeraldTop, AppColors.emerald, AppColors.emeraldDeep],
  stops: [0, .55, 1],
);
const kGoldButton = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFFBE9B8), Color(0xFFE6BE69), Color(0xFFD3A146), Color(0xFFE9C478)],
  stops: [0, .46, .52, 1],
);
final kSage = _down(const [AppColors.sageTop, AppColors.sageBottom]);
final kSageText = _down(const [AppColors.sageTextTop, AppColors.sageTextBottom]);
final kSageLight = _down(const [AppColors.sageLightTop, AppColors.sageLightBottom]);
final kCard = _down(const [AppColors.cardTop, AppColors.cardBottom]);
final kPale = _down(const [Color(0xFFFCF9EF), Color(0xFFE9E2CE)]);
final kWell = _down(const [AppColors.wellTop, AppColors.wellBottom]);
final kVip = _down(const [AppColors.vipTop, AppColors.vipMid, AppColors.vipBottom], const [0, .6, 1]);
final kProgress = _down(const [Color(0xFFFFF0BE), Color(0xFFE4B956), Color(0xFFC9973F)], const [0, .6, 1]);
final kGoldHeading = _down(const [Color(0xFFF6DF9E), Color(0xFFD9AA4D), Color(0xFFA87122)], const [.08, .48, .92]);
const kGoldHighlightLine = Color(0x8CFFFFFF);

/// Plain paper, for places that cannot show the paper picture.
const kCreamBackground = LinearGradient(colors: [AppColors.paper, AppColors.paper]);

ThemeData buildAppTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.emerald, surface: AppColors.paper),
  scaffoldBackgroundColor: AppColors.paper,
  fontFamily: AppText.uiFont,
  fontFamilyFallback: AppText._uiIndic,
  useMaterial3: true,
  splashFactory: NoSplash.splashFactory,
  highlightColor: Colors.transparent,
);
