// OWNER: UI agent. Level map: one long snake-shaped stone trail on paper, with
// carved stones and jewels as levels (spec ui-ux-screens §4.4).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

String biomeFor(int level) => switch (level) {
  <= 10 => "Pip's Backyard",
  <= 100 => 'Garden Meadow',
  <= 200 => 'Bamboo Grove',
  <= 300 => 'Mango Orchard',
  <= 400 => 'Misty Swamp',
  _ => 'Moonlit Jungle',
};

/// The trail repeats every four levels. Places are for a 390 dp wide column;
/// dy counts up from the bottom of the group.
const _groupH = 286.0;
const _designW = 390.0;
const _spots = [Offset(133, 57.5), Offset(257, 85.5), Offset(257, 200.5), Offset(133, 228.5)];

double _offsetOf(int index) => (index ~/ 4) * _groupH + _spots[index % 4].dy;

class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({
    super.key,
    required this.nodes,
    required this.onLevelTap,
    required this.onBack,
    this.currentReward,
    this.banner,
    this.bannerHeight = 0,
  });

  /// Coins for the first clear of the current level (bottom card).
  final int? currentReward;

  /// Level 1 first.
  final List<LevelNodeData> nodes;

  /// Play on an unlocked node.
  final void Function(int level) onLevelTap;
  final VoidCallback onBack;

  /// Ad strip under the map; [bannerHeight] 0 means no strip at all.
  final Widget? banner;
  final double bannerHeight;

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  late final ScrollController _scroll;
  int? _selected;

  /// 0 = near current level (hidden), 1 = scrolled up past current (show down arrow), -1 = scrolled down below current (show up arrow).
  int _arrowDir = 0;

  int get _currentIndex {
    final i = widget.nodes.indexWhere((n) => n.state == NodeState.current);
    return i >= 0 ? i : math.max(0, widget.nodes.length - 1);
  }

  double get _targetOffset => math.max(0.0, _offsetOf(_currentIndex) - 170);

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final delta = _scroll.offset - _targetOffset;
    final next = delta > 260 ? 1 : (delta < -260 ? -1 : 0);
    if (next != _arrowDir && mounted) setState(() => _arrowDir = next);
  }

  void _scrollToCurrentSmooth() {
    if (!_scroll.hasClients) return;
    final dist = (_scroll.offset - _targetOffset).abs();
    final ms = (350 + dist * 0.15).clamp(350, 900).round();
    setState(() => _selected = null);
    _scroll.animateTo(
      _targetOffset,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController(initialScrollOffset: _targetOffset)..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _showJumpDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (ctx) {
        void go() {
          final val = int.tryParse(controller.text);
          if (val == null || val < 1 || val > widget.nodes.length) return;
          Navigator.pop(ctx);
          final targetIndex = val - 1;
          _scroll.jumpTo(math.max(0, _offsetOf(targetIndex) - 170));
          setState(() => _selected = targetIndex);
        }

        return PopupCard(
          children: [
            InkHeading(context.l10n.jumpToLevel, size: 28),
            const SizedBox(height: 4),
            const Flourish(),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              textAlign: TextAlign.center,
              style: AppText.ui(22, weight: 700),
              onSubmitted: (_) => go(),
              decoration: InputDecoration(
                hintText: context.l10n.enterLevel(widget.nodes.length),
                hintStyle: AppText.ui(16, color: AppColors.inkMuted),
                filled: true,
                fillColor: AppColors.wellSoft,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final n in const [1, 50, 100, 200, 300, 400, 500])
                  if (n <= widget.nodes.length)
                    GameButton(
                      label: 'L$n',
                      tone: ButtonTone.cream,
                      expand: false,
                      height: 40,
                      fontSize: 15,
                      onTap: () => controller.text = '$n',
                    ),
              ],
            ),
            const SizedBox(height: 16),
            GameButton(label: context.l10n.go, height: 54, onTap: go),
            const SizedBox(height: 10),
            GameButton(label: context.l10n.cancel, tone: ButtonTone.cream, height: 44, onTap: () => Navigator.pop(ctx)),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nodes = widget.nodes;
    final stars = nodes.fold<int>(0, (a, n) => a + n.stars);
    final focus = nodes.isEmpty ? null : nodes[(_selected ?? _currentIndex).clamp(0, nodes.length - 1)];
    final current = nodes.isEmpty ? null : nodes[_currentIndex];
    final hasBanner = widget.bannerHeight > 0;
    return Scaffold(
      key: AppKeys.mapScreen,
      backgroundColor: AppColors.paper,
      body: Column(
        children: [
          Expanded(
            // The banner strip already keeps clear of the navigation bar.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: hasBanner,
              child: Builder(builder: (context) => _map(context, nodes, stars, focus, current)),
            ),
          ),
          if (hasBanner)
            SafeArea(
              top: false,
              child: SizedBox(height: widget.bannerHeight, child: widget.banner ?? const SizedBox.shrink()),
            ),
        ],
      ),
    );
  }

  Widget _map(
    BuildContext context,
    List<LevelNodeData> nodes,
    int stars,
    LevelNodeData? focus,
    LevelNodeData? current,
  ) => PaperBackground(
    style: PaperStyle.fern,
    child: Stack(
      children: [
        Positioned.fill(
          child: CenteredColumn(
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: EdgeInsets.only(
                top: 130 + MediaQuery.paddingOf(context).top,
                bottom: 110 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: (nodes.length / 4).ceil(),
              itemExtent: _groupH,
              itemBuilder: (_, g) => _TrailGroup(
                group: g,
                nodes: nodes.sublist(g * 4, math.min(nodes.length, g * 4 + 4)),
                last: (g + 1) * 4 >= nodes.length,
                selected: focus?.number,
                onLevelTap: widget.onLevelTap,
              ),
            ),
          ),
        ),
        // Soft paper behind the header, so the title stays readable.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 96 + MediaQuery.paddingOf(context).top,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xF2F3F1E9), Color(0xD9F3F1E9), Color(0x00F3F1E9)],
                  stops: [0, .6, 1],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: CenteredColumn(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
              child: SizedBox(
                height: 50,
                child: Row(
                  children: [
                    RoundButton(
                      label: context.l10n.back,
                      onTap: widget.onBack,
                      child: const LineIconView(LineIcon.back, size: 20),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            focus == null ? context.l10n.levelMap : context.l10n.biome(biomeFor(focus.number)),
                            maxLines: 1,
                            style: AppText.serif(20),
                          ),
                        ),
                      ),
                    ),
                    RoundButton(label: context.l10n.searchLevel, onTap: _showJumpDialog, child: const _SearchIcon()),
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 42,
                      child: GoldEdge(
                        fill: kSageText,
                        radius: 21,
                        highlight: true,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8, right: 12),
                          child: Row(
                            children: [
                              const ArtIcon(Art.star, size: 24),
                              const SizedBox(width: 5),
                              Text('$stars', style: AppText.ui(17, weight: 700, color: AppColors.creamText)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_arrowDir != 0)
          Positioned(
            right: 16,
            bottom: 118,
            child: SafeArea(
              child: RoundButton(
                key: AppKeys.mapJumpToCurrent,
                size: 48,
                label: context.l10n.jumpToCurrent,
                onTap: _scrollToCurrentSmooth,
                child: _DirArrowIcon(down: _arrowDir > 0),
              ),
            ),
          ),
        if (current != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              minimum: const EdgeInsets.only(bottom: 16),
              child: CenteredColumn(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _CurrentCard(
                    node: current,
                    reward: widget.currentReward,
                    onPlay: () => widget.onLevelTap(current.number),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Level, reward and Play for the current level.
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.node, required this.reward, required this.onPlay});
  final LevelNodeData node;
  final int? reward;
  final VoidCallback onPlay;
  @override
  Widget build(BuildContext context) => StoneCard(
    padding: const EdgeInsets.fromLTRB(20, 13, 14, 13),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.levelN(node.number), style: AppText.serif(22)),
              if (reward != null)
                Row(
                  children: [
                    const ArtIcon(Art.coin, size: 20),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text('+$reward', style: AppText.ui(16, weight: 700, color: AppColors.bronze)),
                    ),
                  ],
                ),
            ],
          ),
        ),
        SizedBox(
          width: 138,
          child: GameButton(label: context.l10n.play, height: 54, fontSize: 23, onTap: onPlay),
        ),
      ],
    ),
  );
}

/// Four levels and their part of the trail.
class _TrailGroup extends StatelessWidget {
  const _TrailGroup({
    required this.group,
    required this.nodes,
    required this.last,
    required this.selected,
    required this.onLevelTap,
  });
  final int group;
  final List<LevelNodeData> nodes;
  final bool last;
  final int? selected;
  final void Function(int) onLevelTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final left = (box.maxWidth - _designW) / 2;
      Offset at(int i) => Offset(left + _spots[i].dx, _groupH - _spots[i].dy);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _TrailPainter(left, first: group == 0, end: last ? nodes.length : 0),
              ),
            ),
          ),
          // Higher levels first, so labels of lower ones stay on top.
          for (var i = nodes.length - 1; i >= 0; i--)
            Positioned(
              left: at(i).dx - 62,
              top: at(i).dy - 74,
              width: 124,
              height: 124,
              child: _Node(
                node: nodes[i],
                selected: selected == nodes[i].number,
                onTap: nodes[i].state == NodeState.locked ? null : () => onLevelTap(nodes[i].number),
              ),
            ),
        ],
      );
    },
  );
}

/// The stone trail: round bends like a moving snake, paved across.
class _TrailPainter extends CustomPainter {
  _TrailPainter(this.left, {required this.first, required this.end});
  final double left;
  final bool first;

  /// Levels in the last group; 0 = the trail goes on.
  final int end;

  static Path _centre({required bool first, required int end}) {
    Offset p(int i) => Offset(_spots[i].dx, _groupH - _spots[i].dy);
    const bend = Radius.circular(57.5);
    final path = Path();
    if (first) {
      path.moveTo(p(0).dx - 14, p(0).dy + 2);
      path.lineTo(p(0).dx, p(0).dy);
    } else {
      path.moveTo(p(0).dx - 57.5, _groupH + 1);
      path.lineTo(p(0).dx - 57.5, _groupH);
      path.arcToPoint(p(0), radius: bend);
    }
    if (end == 1) return path;
    path.cubicTo(p(0).dx + 44, p(0).dy, p(1).dx - 44, p(1).dy, p(1).dx, p(1).dy);
    if (end == 2) return path;
    path.arcToPoint(p(2), radius: bend, clockwise: false);
    if (end == 3) return path;
    path.cubicTo(p(2).dx - 44, p(2).dy, p(3).dx + 44, p(3).dy, p(3).dx, p(3).dy);
    if (end == 4) return path;
    path.arcToPoint(Offset(p(3).dx - 57.5, 0), radius: bend);
    path.lineTo(p(3).dx - 57.5, -1);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(left, 0);
    final path = _centre(first: first, end: end);
    Paint s(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = first || end > 0 ? StrokeCap.round : StrokeCap.butt;
    canvas.drawPath(
      path.shift(const Offset(2, 5)),
      s(const Color(0x59544420), 54)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(path, s(const Color(0xFF7D745A), 56));
    final stone = s(const Color(0xFFCFC6B0), 51);
    canvas.drawPath(path, stone);
    canvas.drawPath(path, s(const Color(0xFFD9D1BD), 34));
    // Paving: joints across the trail, a lighter line beside each.
    final joint = Paint()
      ..color = const Color(0x8C6E654C)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final light = Paint()
      ..color = const Color(0x73FFFFFF)
      ..strokeWidth = 1.2;
    final moss = Paint();
    final rnd = math.Random(11);
    for (final m in path.computeMetrics()) {
      final n = (m.length / 17).round();
      for (var i = 0; i < n; i++) {
        final t = m.getTangentForOffset((i + .5) * m.length / n)!;
        final nrm = Offset(-t.vector.dy, t.vector.dx);
        final bow = t.vector * 3.0;
        final line = Path()
          ..moveTo((t.position + nrm * 25).dx, (t.position + nrm * 25).dy)
          ..quadraticBezierTo(
            (t.position + bow).dx,
            (t.position + bow).dy,
            (t.position - nrm * 25).dx,
            (t.position - nrm * 25).dy,
          );
        canvas.drawPath(line, joint..style = PaintingStyle.stroke);
        canvas.drawPath(line.shift(t.vector * 1.6), light..style = PaintingStyle.stroke);
        for (final side in const [-1.0, 1.0]) {
          if (rnd.nextDouble() > .42) continue;
          final at = t.position + nrm * side * (26 + rnd.nextDouble() * 3);
          for (var k = 0; k < 7; k++) {
            moss.color = const [Color(0xFF54762E), Color(0xFF6B9040), Color(0xFF83A852)][rnd.nextInt(3)];
            canvas.drawCircle(
              at + Offset((rnd.nextDouble() - .5) * 13, (rnd.nextDouble() - .5) * 9),
              1.6 + rnd.nextDouble() * 1.9,
              moss,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter o) => o.left != left || o.end != end || o.first != first;
}

/// One level: carved stone, jewel, chest, flame, ribbon and stars.
class _Node extends StatelessWidget {
  const _Node({required this.node, required this.selected, required this.onTap});
  final LevelNodeData node;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = node;
    final current = n.state == NodeState.current, cleared = n.state == NodeState.cleared;
    final locked = n.state == NodeState.locked;
    final gift = n.number % 10 == 0 && !cleared;
    final (look, d) = current
        ? (_Look.emerald, 62.0)
        : n.number == 500
        ? (_Look.ruby, 66.0)
        : n.isHard && !cleared
        ? (_Look.amber, 56.0)
        : (_Look.stone, 52.0);
    const cx = 62.0, cy = 74.0;
    return Pressable(
      key: AppKeys.mapNode(n.number),
      onTap: onTap,
      semanticLabel:
          '${l.levelN(n.number)}${n.isHard ? ', ${l.hardLower}' : ''}, ${switch (n.state) {
            NodeState.locked => l.lockedLower,
            NodeState.current => l.currentLower,
            NodeState.cleared => l.nStars(n.stars),
          }}',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (current) const Positioned(left: cx - 56, top: cy - 56, child: _Halo(size: 112)),
          Positioned(
            left: cx - d / 2,
            top: cy - d / 2,
            child: CustomPaint(
              size: Size.square(d),
              painter: _StonePainter(look, selected: selected && !current),
            ),
          ),
          Positioned(
            left: cx - d / 2,
            top: cy - d / 2,
            width: d,
            height: d,
            child: Center(
              child: Opacity(
                opacity: locked ? .8 : 1,
                child: _EdgedText('${n.number}', size: n.number > 99 ? 20 : 25),
              ),
            ),
          ),
          if (cleared)
            Positioned(
              left: cx - 33,
              top: cy + 17,
              child: Row(
                children: [
                  for (var k = 0; k < 3; k++)
                    Padding(
                      padding: EdgeInsets.only(top: k == 1 ? 5 : 0),
                      child: ArtIcon(k < n.stars ? Art.star : Art.starEmpty, size: 22),
                    ),
                ],
              ),
            ),
          if (locked) const Positioned(left: cx + 12, top: cy - 34, child: ArtIcon(Art.lock, size: 25)),
          if (gift) const Positioned(left: cx - 21, top: cy - 62, child: ArtIcon(Art.gift, size: 42)),
          if (n.isHard && !cleared && !gift && !current)
            const Positioned(left: cx - 13, top: cy - 46, child: ArtIcon(Art.flame, size: 26)),
          if (current)
            const Positioned(
              left: cx - 39,
              top: cy - 88,
              child: IgnorePointer(child: PipView(PipPose.curious, width: 78)),
            ),
          if (current || (!cleared && (n.isHard || n.isIntro)))
            Positioned(
              left: 0,
              right: 0,
              top: cy + (current ? 27 : 21),
              child: Center(
                child: Ribbon(
                  current ? l.levelN(n.number) : (n.isHard ? l.hard : l.newBadge),
                  fontSize: current ? 14 : 12.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cream number with a dark edge, readable on stone and jewels.
class _EdgedText extends StatelessWidget {
  const _EdgedText(this.text, {required this.size});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Text(
        text,
        textScaler: TextScaler.noScaling,
        style: AppText.ui(size, weight: 700, height: 1).copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.4
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF3E3A1E),
        ),
      ),
      Text(
        text,
        textScaler: TextScaler.noScaling,
        style: AppText.ui(size, weight: 700, height: 1, color: const Color(0xFFFBE7B0)),
      ),
    ],
  );
}

enum _Look {
  stone([Color(0xFFD8D3C4), Color(0xFFA9A594), Color(0xFF7E7A6A)], Color(0xFF6A6656)),
  emerald([Color(0xFF63C08E), Color(0xFF15734A), Color(0xFF0A3F27)], Color(0xFF0A3320)),
  amber([Color(0xFFF2AE63), Color(0xFFC25A12), Color(0xFF7C2F05)], Color(0xFF5E2304)),
  ruby([Color(0xFFEE7C88), Color(0xFFB3122A), Color(0xFF6B0818)], Color(0xFF4E0511));

  const _Look(this.colors, this.side);
  final List<Color> colors;
  final Color side;
}

class _StonePainter extends CustomPainter {
  _StonePainter(this.look, {required this.selected});
  final _Look look;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    final box = Rect.fromCircle(center: c, radius: r);
    if (selected) canvas.drawCircle(c, r + 7, Paint()..color = const Color(0x8CFFCD5A));
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(2, r * .42), width: r * 2.15, height: r * 1.7),
      Paint()
        ..color = const Color(0x73352A12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(c + const Offset(0, 4), r, Paint()..color = look.side);
    final jewel = look != _Look.stone;
    if (jewel) {
      canvas.drawCircle(c, r, Paint()..shader = kGoldLine.createShader(box));
    }
    final inner = jewel ? r - 3.5 : r;
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.5),
          radius: 1.05,
          colors: look.colors,
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: inner)),
    );
    // Carved ring on stone, light edge on jewels.
    canvas.drawCircle(
      c,
      inner - (jewel ? 2.5 : 5),
      Paint()
        ..color = jewel ? const Color(0x59FFFFFF) : const Color(0x664A4636)
        ..style = PaintingStyle.stroke
        ..strokeWidth = jewel ? 1.2 : 1.6,
    );
    if (!jewel) {
      canvas.drawCircle(
        c + const Offset(.8, 1),
        inner - 5,
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    }
  }

  @override
  bool shouldRepaint(_StonePainter o) => o.look != look || o.selected != selected;
}

/// Soft green light that breathes behind the current level.
class _Halo extends StatefulWidget {
  const _Halo({required this.size});
  final double size;
  @override
  State<_Halo> createState() => _HaloState();
}

class _HaloState extends State<_Halo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context) || PipView.stillOnly) {
      _c
        ..stop()
        ..value = .6;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .55, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: SizedBox.square(
      dimension: widget.size,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Color(0xD93CC86E), Color(0xA63CC86E), Color(0x003CC86E)],
            stops: [0, .62, 1],
          ),
        ),
      ),
    ),
  );
}

class _SearchIcon extends StatelessWidget {
  const _SearchIcon();
  @override
  Widget build(BuildContext context) => SizedBox(width: 18, height: 18, child: CustomPaint(painter: _SearchPainter()));
}

class _SearchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.iconGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(7.5, 7.5), 5.2, p);
    canvas.drawLine(const Offset(11.5, 11.5), const Offset(16, 16), p);
  }

  @override
  bool shouldRepaint(_SearchPainter o) => false;
}

class _DirArrowIcon extends StatelessWidget {
  const _DirArrowIcon({required this.down});
  final bool down;
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 22, height: 22, child: CustomPaint(painter: _DirArrowPainter(down)));
}

class _DirArrowPainter extends CustomPainter {
  _DirArrowPainter(this.down);
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.iconGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final path = Path();
    if (down) {
      path
        ..moveTo(w * 0.5, h * 0.2)
        ..lineTo(w * 0.5, h * 0.78)
        ..moveTo(w * 0.24, h * 0.54)
        ..lineTo(w * 0.5, h * 0.8)
        ..lineTo(w * 0.76, h * 0.54);
    } else {
      path
        ..moveTo(w * 0.5, h * 0.8)
        ..lineTo(w * 0.5, h * 0.22)
        ..moveTo(w * 0.24, h * 0.46)
        ..lineTo(w * 0.5, h * 0.2)
        ..lineTo(w * 0.76, h * 0.46);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_DirArrowPainter o) => o.down != down;
}
