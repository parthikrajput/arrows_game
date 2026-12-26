// OWNER: UI agent. Canvas: Settings.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_info.dart';
import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../popups/popups.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onToggle,
    required this.onBack,
    this.onLanguage,
    this.onPrivacyChoices,
    this.onReportProblem,
    this.onRestorePurchases,
    this.cloudSave,
    this.onCloudSave,
  });
  final SettingsData settings;
  final void Function(SettingKey) onToggle;
  final VoidCallback onBack;

  /// 'en', 'gu' or 'hi'.
  final void Function(String code)? onLanguage;
  final VoidCallback? onPrivacyChoices;
  final VoidCallback? onReportProblem;
  final VoidCallback? onRestorePurchases;

  /// Null hides the "Google Play Games" row.
  final CloudSaveData? cloudSave;

  /// Links Play Games, or backs up now when already linked.
  final VoidCallback? onCloudSave;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const languages = {'en': 'English', 'gu': 'ગુજરાતી', 'hi': 'हिन्दी'};

  Widget _link(String label, _Glyph icon, VoidCallback? onTap, {Key? key, String? trailing}) => Pressable(
    key: key,
    onTap: onTap,
    semanticLabel: label,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      child: Row(
        children: [
          IconWell(child: _SettingGlyph(icon)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.nunito(16))),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(trailing, style: AppText.nunito(14, color: AppColors.muted)),
            ),
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: _SettingGlyph(_Glyph.chevron, size: 16, color: AppColors.inkMuted),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _page(context, widget);

  Future<void> _pickLanguage(BuildContext context) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in _SettingsScreenState.languages.entries)
              ListTile(
                key: AppKeys.settingsLanguageOption(e.key),
                title: Text(e.value, style: AppText.nunito(17)),
                trailing: e.key == widget.settings.language
                    ? const _SettingGlyph(_Glyph.check, color: AppColors.emerald)
                    : null,
                onTap: () => Navigator.pop(c, e.key),
              ),
          ],
        ),
      ),
    );
    if (code != null) widget.onLanguage?.call(code);
  }

  Widget _page(BuildContext context, SettingsScreen w) => Scaffold(
    body: CreamBackground(
      leaves: false,
      child: SafeArea(
        child: CenteredColumn(
          child: Column(
            children: [
              ScreenHeader(title: context.l10n.settings, onBack: w.onBack),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    SettingsList(settings: w.settings, onToggle: w.onToggle, cloudSave: w.cloudSave),
                    const SizedBox(height: 14),
                    SectionLabel(context.l10n.sectionMore),
                    StoneCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      child: Column(
                        children: [
                          _link(
                            context.l10n.language,
                            _Glyph.language,
                            w.onLanguage == null ? null : () => _pickLanguage(context),
                            key: AppKeys.settingsLanguage,
                            trailing: languages[w.settings.language],
                          ),
                          _link(
                            context.l10n.privacyChoices,
                            _Glyph.privacy,
                            w.onPrivacyChoices,
                            key: AppKeys.settingsPrivacy,
                          ),
                          if (w.cloudSave case final cloud?)
                            _link(
                              context.l10n.cloudSave,
                              _Glyph.cloud,
                              cloud.busy ? null : w.onCloudSave,
                              key: AppKeys.settingsCloud,
                              trailing: cloud.busy
                                  ? context.l10n.cloudSaveBusy
                                  : cloud.linked
                                  ? context.l10n.cloudSaveOn
                                  : cloud.failed
                                  ? context.l10n.cloudSaveRetry
                                  : context.l10n.cloudSaveLink,
                            ),
                          _link(
                            context.l10n.restorePurchases,
                            _Glyph.restore,
                            w.onRestorePurchases,
                            key: AppKeys.settingsRestore,
                          ),
                          _link(
                            context.l10n.reportProblem,
                            _Glyph.flag,
                            w.onReportProblem,
                            key: AppKeys.settingsReport,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Snake Slither · v$appVersion',
                      textAlign: TextAlign.center,
                      style: AppText.nunito(12, color: AppColors.muted),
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

/// Canvas toggle: 50 × 30 track, white 24 px knob.
class GameSwitch extends StatelessWidget {
  const GameSwitch({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final VoidCallback onChanged;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    child: Pressable(
      onTap: onChanged,
      child: SizedBox(
        width: 54,
        height: 48,
        child: Center(child: SwitchTrack(on: value)),
      ),
    ),
  );
}

/// Green track and gold knob when on, pale when off. Only the picture.
class SwitchTrack extends StatelessWidget {
  const SwitchTrack({super.key, required this.on, this.compact = false});
  final bool on;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final w = compact ? 40.0 : 50.0, h = compact ? 22.0 : 27.0;
    return AnimatedContainer(
      duration: AppMotion.fast,
      width: w,
      height: h,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(h / 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on ? const [Color(0xFF23744A), Color(0xFF3F9A68)] : const [Color(0xFFBFB7A3), Color(0xFFD6CFBD)],
        ),
        border: Border.all(color: on ? AppColors.emeraldDeep : const Color(0xFF8F8770)),
      ),
      child: AnimatedAlign(
        duration: AppMotion.fast,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: on ? kGoldButton : kPale,
              border: Border.all(color: on ? AppColors.goldLo : const Color(0xFFB0A789)),
              boxShadow: const [BoxShadow(color: Color(0x40000000), offset: Offset(0, 1), blurRadius: 2)],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.first = false,
  });
  final Widget icon;
  final String label;
  final bool value;
  final VoidCallback onChanged;
  final bool first;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    decoration: BoxDecoration(
      border: first ? null : const Border(top: BorderSide(color: Color(0xFFEFE8D2))),
    ),
    child: Row(
      children: [
        IconWell(child: icon),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: AppText.nunito(16))),
        GameSwitch(value: value, onChanged: onChanged, label: label),
      ],
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
    child: Row(
      children: [
        Text(text, style: AppText.serif(15, color: AppColors.bronze).copyWith(letterSpacing: 1)),
        const SizedBox(width: 10),
        const Expanded(
          child: SizedBox(
            height: 1.5,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.gold, Color(0x00C9973F)])),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Small sunk square behind a setting icon.
class IconWell extends StatelessWidget {
  const IconWell({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: kWell,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: AppColors.innerLine),
    ),
    child: child,
  );
}

enum _Glyph { language, privacy, restore, flag, moon, battery, report, chevron, check, cloud }

/// Line icons used only in Settings, same stroke as [LineIconView].
class _SettingGlyph extends StatelessWidget {
  const _SettingGlyph(this.glyph, {this.size = 20, this.color = AppColors.bronze});
  final _Glyph glyph;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _GlyphPainter(glyph, color)),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);
  final _Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(List<Offset> pts, {bool close = false}) => canvas.drawPath(Path()..addPolygon(pts, close), p);
    switch (glyph) {
      case _Glyph.language:
        canvas.drawCircle(const Offset(12, 12), 9, p);
        canvas.drawOval(Rect.fromCenter(center: const Offset(12, 12), width: 8, height: 18), p);
        line(const [Offset(3.4, 12), Offset(20.6, 12)]);
      case _Glyph.privacy:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..lineTo(20, 6)
            ..lineTo(20, 11)
            ..quadraticBezierTo(20, 18, 12, 21)
            ..quadraticBezierTo(4, 18, 4, 11)
            ..lineTo(4, 6)
            ..close(),
          p,
        );
        line(const [Offset(8.6, 12), Offset(11, 14.4), Offset(15.4, 9.6)]);
      case _Glyph.restore:
        canvas.drawArc(Rect.fromCircle(center: const Offset(12.5, 12), radius: 8.2), 3.5, 5.0, false, p);
        line(const [Offset(3.2, 4.6), Offset(4.6, 9.4), Offset(9.4, 8.4)]);
      case _Glyph.flag:
        line(const [
          Offset(5.5, 21),
          Offset(5.5, 4),
          Offset(18.5, 4),
          Offset(15.6, 8.6),
          Offset(18.5, 13),
          Offset(5.5, 13),
        ]);
      case _Glyph.moon:
        canvas.drawPath(
          Path()
            ..moveTo(19.5, 14.4)
            ..arcToPoint(const Offset(9.6, 4.5), radius: const Radius.circular(8.3))
            ..arcToPoint(
              const Offset(19.5, 14.4),
              radius: const Radius.circular(8.6),
              largeArc: true,
              clockwise: false,
            ),
          p,
        );
      case _Glyph.battery:
        canvas.drawRRect(RRect.fromLTRBR(3, 7.5, 18.5, 16.5, const Radius.circular(2.4)), p);
        line(const [Offset(21.4, 10.8), Offset(21.4, 13.2)]);
        line(const [Offset(6.8, 12), Offset(11.2, 12)]);
      case _Glyph.report:
        line(const [Offset(4.5, 20), Offset(4.5, 13)]);
        line(const [Offset(12, 20), Offset(12, 4)]);
        line(const [Offset(19.5, 20), Offset(19.5, 9)]);
      case _Glyph.chevron:
        line(const [Offset(8.5, 5), Offset(15.5, 12), Offset(8.5, 19)]);
      case _Glyph.check:
        line(const [Offset(4.5, 12.5), Offset(9.8, 17.8), Offset(19.5, 7)]);
      case _Glyph.cloud:
        canvas.drawPath(
          Path()
            ..moveTo(7, 18.5)
            ..arcToPoint(const Offset(6.4, 11), radius: const Radius.circular(3.8))
            ..arcToPoint(const Offset(16.4, 9.2), radius: const Radius.circular(5.4))
            ..arcToPoint(const Offset(17.5, 18.5), radius: const Radius.circular(4.6))
            ..close(),
          p,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter o) => o.glyph != glyph || o.color != color;
}

Widget settingsIcon(SettingKey k) => switch (k) {
  SettingKey.sound => const LineIconView(LineIcon.sound, size: 20, color: AppColors.bronze),
  SettingKey.music => const LineIconView(LineIcon.music, size: 20, color: AppColors.bronze),
  SettingKey.haptics => const LineIconView(LineIcon.haptics, size: 20, color: AppColors.bronze),
  SettingKey.colourBlind => const LineIconView(LineIcon.contrast, size: 20, color: AppColors.bronze),
  SettingKey.reducedMotion => const LineIconView(LineIcon.motion, size: 20, color: AppColors.bronze),
  SettingKey.brightNights => const _SettingGlyph(_Glyph.moon),
  SettingKey.batterySaver => const _SettingGlyph(_Glyph.battery),
  SettingKey.shareDiagnostics => const _SettingGlyph(_Glyph.report),
};
