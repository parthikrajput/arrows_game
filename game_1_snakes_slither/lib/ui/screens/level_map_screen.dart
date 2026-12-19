// OWNER: UI agent. Canvas: LevelMap.dc.html (+ the level card at the bottom).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

const biomes = [
  (name: "Pip's Backyard", from: 1, to: 10, icon: 'ðŸ¡'),
  (name: 'Garden Meadow', from: 11, to: 100, icon: 'ðŸŒ¿'),
  (name: 'Bamboo Grove', from: 101, to: 200, icon: 'ðŸŽ‹'),
  (name: 'Mango Orchard', from: 201, to: 300, icon: 'ðŸ¥­'),
  (name: 'Misty Swamp', from: 301, to: 400, icon: 'ðŸŒ«ï¸'),
  (name: 'Moonlit Jungle', from: 401, to: 500, icon: 'ðŸŒ™'),
];

String biomeFor(int level) => switch (level) {
  <= 10 => "Pip's Backyard",
  <= 100 => 'Garden Meadow',
  <= 200 => 'Bamboo Grove',
  <= 300 => 'Mango Orchard',
  <= 400 => 'Misty Swamp',
  _ => 'Moonlit Jungle',
};

const _rowH = 96.0;

class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({
    super.key,
    required this.nodes,
    required this.onLevelTap,
    required this.onBack,
  });

  /// Level 1 first.
  final List<LevelNodeData> nodes;

  /// Play on an unlocked node.
  final void Function(int level) onLevelTap;
  final VoidCallback onBack;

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

  double get _targetOffset => math.max(0.0, (_currentIndex - 2) * _rowH);

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final delta = _scroll.offset - _targetOffset;
    final next = delta > _rowH * 1.8 ? 1 : (delta < -_rowH * 1.8 ? -1 : 0);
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
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.rocket_launch_rounded, color: AppColors.emerald),
            const SizedBox(width: 8),
            Text(context.l10n.jumpToLevel, style: AppText.fredoka(20)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                hintText: context.l10n.enterLevel(widget.nodes.length),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final n in [1, 50, 100, 200, 300, 400, 500])
                  if (n <= widget.nodes.length) ActionChip(label: Text('L$n'), onPressed: () => controller.text = '$n'),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val != null && val >= 1 && val <= widget.nodes.length) {
                Navigator.pop(ctx);
                final targetIndex = val - 1;
                _scroll.jumpTo(math.max(0, (targetIndex - 2) * _rowH));
                setState(() => _selected = targetIndex);
              }
            },
            child: Text(context.l10n.go),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nodes = widget.nodes;
    final stars = nodes.fold<int>(0, (a, n) => a + n.stars);
    final focus = nodes.isEmpty ? null : nodes[(_selected ?? _currentIndex).clamp(0, nodes.length - 1)];
    return Scaffold(
      key: AppKeys.mapScreen,
      backgroundColor: AppColors.grass,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/map_bg.jpg',
              fit: BoxFit.cover,
              repeat: ImageRepeat.repeatY,
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: CenteredColumn(
              child: ListView.builder(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.only(top: 110, bottom: 90),
                itemCount: nodes.length,
                itemExtent: _rowH,
                itemBuilder: (_, i) => _MapRow(
                  index: i,
                  node: nodes[i],
                  last: i == nodes.length - 1,
                  selected: focus?.number == nodes[i].number,
                  onTap: nodes[i].state == NodeState.locked ? null : () => widget.onLevelTap(nodes[i].number),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 180,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x9E042816), Color(0x00042816)],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: CenteredColumn(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 52,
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
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              focus == null ? context.l10n.levelMap : context.l10n.biome(biomeFor(focus.number)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.fredoka(20, color: Colors.white).copyWith(
                                shadows: const [Shadow(color: Color(0x59000000), offset: Offset(0, 2), blurRadius: 6)],
                              ),
                            ),
                          ),
                          RoundButton(
                            size: 36,
                            label: context.l10n.searchLevel,
                            onTap: _showJumpDialog,
                            child: const _SearchIcon(),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            height: 36,
                            padding: const EdgeInsets.only(left: 7, right: 10),
                            decoration: BoxDecoration(
                              color: const Color(0x8C04341E),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0x2EFFFFFF)),
                            ),
                            child: Row(
                              children: [
                                const ArtIcon(Art.star, size: 20),
                                const SizedBox(width: 6),
                                Text('$stars', style: AppText.fredoka(16, color: Colors.white)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_arrowDir != 0)
            Positioned(
              right: 16,
              bottom: 24,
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
        ],
      ),
    );
  }
}

/// Node x position along the winding path, as a fraction of the width.
double _xAt(double i) => .5 + .2 * math.sin(i * 1.15);

class _MapRow extends StatelessWidget {
  const _MapRow({
    required this.index,
    required this.node,
    required this.last,
    required this.selected,
    required this.onTap,
  });
  final int index;
  final LevelNodeData node;
  final bool last;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final w = box.maxWidth;
      final cx = _xAt(index.toDouble()) * w;
      final current = node.state == NodeState.current;
      final r = current
          ? 27.0
          : node.state == NodeState.cleared
          ? 22.0
          : 20.0;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _PathPainter(index, last, node.state != NodeState.locked)),
          ),
          Positioned(
            left: cx - 40,
            top: _rowH / 2 - 40,
            width: 80,
            height: 80,
            child: Pressable(
              key: AppKeys.mapNode(node.number),
              onTap: onTap,
              semanticLabel:
                  '${context.l10n.levelN(node.number)}${node.isHard ? ', ${context.l10n.hardLower}' : ''}, ${switch (node.state) {
                    NodeState.locked => context.l10n.lockedLower,
                    NodeState.current => context.l10n.currentLower,
                    NodeState.cleared => context.l10n.nStars(node.stars),
                  }}',
              child: CustomPaint(painter: _NodePainter(node, r, selected, hardLabel: context.l10n.hard)),
            ),
          ),
          if (current)
            Positioned(
              left: cx - 22,
              top: _rowH / 2 - r - 44,
              child: const _SnakeMarker(),
            ),
          if (node.isIntro && node.state != NodeState.cleared)
            Positioned(
              left: cx - 22,
              top: _rowH / 2 + r - 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(context.l10n.newBadge, style: AppText.nunito(10, color: Colors.white, spacing: .4)),
              ),
            ),
          if (node.number % 10 == 0 && node.state != NodeState.cleared)
            Positioned(
              left: cx + (cx > w / 2 ? -r - 44 : r + 10),
              top: _rowH / 2 - 18,
              child: const ArtIcon(Art.gift, size: 34),
            ),
        ],
      );
    },
  );
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.i, this.last, this.reached);
  final int i;
  final bool last;
  final bool reached;

  @override
  void paint(Canvas canvas, Size size) {
    // Row i's node sits at the centre; the list is reversed, so the next level is above.
    final path = Path();
    final from = i == 0 ? 0.0 : -0.5;
    final to = last ? 0.0 : 0.5;
    var first = true;
    for (var t = from; t <= to + 1e-6; t += .05) {
      final p = Offset(_xAt(i + t) * size.width, size.height / 2 - t * size.height);
      if (first) {
        path.moveTo(p.dx, p.dy);
        first = false;
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    Paint s(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.butt;
    canvas.drawPath(path, s(const Color(0x593E5F22), 44)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(path, s(const Color(0xFFB8915A), 34));
    canvas.drawPath(path, s(const Color(0xFFD9BC85), 26));
    for (final m in path.computeMetrics()) {
      for (var d = 4.0; d < m.length; d += 20) {
        final p = m.getTangentForOffset(d)!.position;
        canvas.drawCircle(
          p,
          reached ? 2.6 : 2,
          Paint()..color = reached ? const Color(0xE6F4B72F) : const Color(0xE6E9D3A2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter o) => o.i != i || o.last != last || o.reached != reached;
}

class _NodePainter extends CustomPainter {
  _NodePainter(this.n, this.r, this.selected, {this.hardLabel = 'HARD'});
  final LevelNodeData n;
  final String hardLabel;
  final double r;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final (Color lip, List<Color> grad, Color text) = switch (n.state) {
      NodeState.cleared => (
        const Color(0xFFB97A08),
        const [Color(0xFFFFF2A8), Color(0xFFF9C93A), Color(0xFFD98E10)],
        const Color(0xFF7A4A00),
      ),
      NodeState.current => (
        AppColors.lip,
        const [Color(0xFF4FD08A), AppColors.emerald, AppColors.forest],
        Colors.white,
      ),
      NodeState.locked => (
        const Color(0xFF6E746C),
        const [Color(0xFFF4F2EA), Color(0xFFC9C8BE), Color(0xFF9DA197)],
        const Color(0xFF4E554E),
      ),
    };
    if (selected && n.state != NodeState.current) {
      canvas.drawCircle(c, r + 8, Paint()..color = const Color(0x73A8D94F));
    }
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, r * .5), width: r * 2.2, height: r * .7),
      Paint()..color = const Color(0x40000000),
    );
    canvas.drawCircle(
      c + const Offset(0, 4),
      r,
      Paint()..color = n.isHard && n.state != NodeState.current ? const Color(0xFF8E1B16) : lip,
    );
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.24, -.4),
          radius: .8,
          colors: grad,
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    if (n.isHard) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = AppColors.hardRed
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    } else if (n.state == NodeState.current) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    } else if (n.state == NodeState.cleared) {
      canvas.drawCircle(
        c,
        r - 6,
        Paint()
          ..color = const Color(0xCCFFF3B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    final tp = TextPainter(
      text: TextSpan(
        text: '${n.number}',
        style: AppText.fredoka(n.number > 99 ? r * .62 : r * .86, weight: 700, color: text),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    if (n.state == NodeState.cleared) {
      for (var k = 0; k < 3; k++) {
        _star(canvas, c + Offset((k - 1) * 16.0, -r - 9 + (k == 1 ? -3 : 0)), k < n.stars);
      }
    }
    if (n.isHard) {
      final label = TextPainter(
        text: TextSpan(
          text: hardLabel,
          style: AppText.nunito(9, color: Colors.white, spacing: .5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final b = Rect.fromCenter(center: c + Offset(0, r + 4), width: label.width + 10, height: 14);
      canvas.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(7)), Paint()..color = AppColors.hardRed);
      label.paint(canvas, b.center - Offset(label.width / 2, label.height / 2));
    }
  }

  void _star(Canvas canvas, Offset c, bool on) {
    final p = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final rr = k.isEven ? 6.5 : 3.0;
      final o = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = on ? const Color(0xFFFFD84A) : const Color(0xFFD8D2BE));
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFB97A08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_NodePainter o) => o.n != n || o.selected != selected || o.hardLabel != hardLabel;
}

class _SnakeMarker extends StatefulWidget {
  const _SnakeMarker();

  @override
  State<_SnakeMarker> createState() => _SnakeMarkerState();
}

class _SnakeMarkerState extends State<_SnakeMarker> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = _ctrl.value;
        final bob = math.sin(t * math.pi) * -6.0;
        final sway = math.sin(t * math.pi * 2) * 0.08;
        final pulse = 1.0 + math.sin(t * math.pi) * 0.05;
        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.rotate(
            angle: sway,
            child: Transform.scale(scale: pulse, child: child),
          ),
        );
      },
      child: SizedBox(
        width: 44,
        height: 44,
        child: Image.asset('assets/images/pip_hero.png', fit: BoxFit.contain),
      ),
    );
  }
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
      ..color = AppColors.forest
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
  Widget build(BuildContext context) => SizedBox(width: 22, height: 22, child: CustomPaint(painter: _DirArrowPainter(down)));
}

class _DirArrowPainter extends CustomPainter {
  _DirArrowPainter(this.down);
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.forest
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
