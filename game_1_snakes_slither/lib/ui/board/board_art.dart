// OWNER: UI agent. Pictures the board is painted with (assets/images/board):
// stone floor, frame, snake skins and heads, obstacle sprites. Loaded once;
// until then the painter shows plain shapes, so nothing ever waits for art.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../contracts/view_models.dart';

/// Sprites in obstacles.webp, left to right, 10 per row.
const _spriteNames = [
  'rock', 'cage', 'knot', //
  'flower_red',
  'flower_green',
  'flower_blue',
  'flower_yellow',
  'flower_purple',
  'flower_orange',
  'flower_pink',
  'flower_teal',
  'way_up',
  'way_right',
  'way_down',
  'way_left',
  'burrow_gold',
  'burrow_teal',
  'burrow_ruby',
  'home',
  'lever_l',
  'lever_r', //
  'twig_closed',
  'twig_open',
  'lily',
  'bump_a',
  'bump_b',
  'mound',
  'plate',
  'gate_closed',
  'gate_open',
  'gem',
  'lotus',
  'lotus_open',
  'rootbridge', 'twigbridge', 'twig_broken', 'fern_l', 'fern_r', 'vine', 'berry', 'mud', 'pad', 'gear', //
  'arch_red', 'arch_green', 'arch_blue', 'arch_yellow', 'arch_purple', 'arch_orange', 'arch_pink', 'arch_teal',
  'petal_red',
  'petal_green',
  'petal_blue',
  'petal_yellow',
  'petal_purple',
  'petal_orange',
  'petal_pink',
  'petal_teal', //
  'beetle', 'nest', 'hedge',
];

/// The large sprites in obstacles_big.webp.
enum BigSprite {
  stump(Rect.fromLTWH(0, 0, 336, 336)),
  mongoose(Rect.fromLTWH(336, 0, 336, 336)),
  king(Rect.fromLTWH(640, 0, 476, 476)),
  log(Rect.fromLTWH(0, 480, 476, 196));

  const BigSprite(this.src);
  final Rect src;
}

class BoardArt {
  BoardArt._(this.floor, this.frame, this.heads, this.sprites, this.big, this.skins);

  final ui.Image floor, frame, heads, sprites, big;
  final Map<SnakeColor, ui.Image> skins;

  /// Set once every picture is decoded; the board repaints then.
  static final ready = ValueNotifier<BoardArt?>(null);
  static Future<void>? _loading;

  /// Safe to call often. A failed load is tried again on the next call.
  static Future<void> load([AssetBundle? bundle]) => _loading ??= _load(bundle ?? rootBundle).catchError((Object _) {
    _loading = null;
  });

  static Future<void> _load(AssetBundle bundle) async {
    Future<ui.Image> img(String name) async {
      final data = await bundle.load('assets/images/board/$name.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    }

    final a = await Future.wait([
      for (final n in const ['floor', 'frame', 'heads', 'obstacles', 'obstacles_big']) img(n),
    ]);
    final s = await Future.wait([for (final c in SnakeColor.values) img('skin_${c.name}')]);
    ready.value = BoardArt._(a[0], a[1], a[2], a[3], a[4], {for (final c in SnakeColor.values) c: s[c.index]});
  }

  static final _index = {for (var i = 0; i < _spriteNames.length; i++) _spriteNames[i]: i};
  static const _side = 196.0;

  /// A sprite covers 1.4 cells: its cell plus room for leaves and shadow.
  static const spriteCells = 1.4;

  /// Paints sprite [name] centred on [at]; one cell = [unit] canvas units.
  void sprite(
    Canvas canvas,
    String name,
    Offset at,
    double unit, {
    double angle = 0,
    double alpha = 1,
    double scale = 1,
  }) {
    final i = _index[name];
    if (i == null) return;
    final src = Rect.fromLTWH(i % 10 * _side, i ~/ 10 * _side, _side, _side).deflate(.5);
    _draw(canvas, sprites, src, at, unit * spriteCells * scale, unit * spriteCells * scale, angle, alpha);
  }

  void bigSprite(Canvas canvas, BigSprite s, Offset at, double unit, {double angle = 0}) =>
      _draw(canvas, big, s.src, at, unit * s.src.width / 140, unit * s.src.height / 140, angle, 1);

  /// A fallen log of [cells] cells, built from the ends and middle of the picture.
  void log(Canvas canvas, Offset centre, int cells, double unit, {required bool horizontal}) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    if (!horizontal) canvas.rotate(math.pi / 2);
    final p = Paint()..filterQuality = FilterQuality.medium;
    final h = unit * 1.4, end = unit * 1.2, w = unit * (cells + .4);
    const s = BigSprite.log;
    final top = s.src.top;
    final mid = w - 2 * end;
    if (mid > 0) {
      canvas.drawImageRect(
        big,
        Rect.fromLTWH(168, top, 140, 196),
        Rect.fromLTWH(-w / 2 + end - .05, -h / 2, mid + .1, h),
        p,
      );
    }
    canvas.drawImageRect(big, Rect.fromLTWH(0, top, 168, 196), Rect.fromLTWH(-w / 2, -h / 2, end, h), p);
    canvas.drawImageRect(big, Rect.fromLTWH(308, top, 168, 196), Rect.fromLTWH(w / 2 - end, -h / 2, end, h), p);
    canvas.restore();
  }

  static void _draw(Canvas canvas, ui.Image img, Rect src, Offset at, double w, double h, double angle, double alpha) {
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, alpha);
    if (angle == 0) {
      canvas.drawImageRect(img, src, Rect.fromCenter(center: at, width: w, height: h), p);
      return;
    }
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    canvas.drawImageRect(img, src, Rect.fromCenter(center: Offset.zero, width: w, height: h), p);
    canvas.restore();
  }

  /// Stone frame around [inner], [d] thick: four corners, and edges that
  /// repeat mirrored so they never stretch.
  void paintFrame(Canvas canvas, Rect inner, double d) {
    const px = 864.0, band = 45.0, corner = 135.0, run = px - 2 * corner;
    final k = d / band;
    final o = inner.inflate(d), c = corner * k, p = Paint()..filterQuality = FilterQuality.medium;
    void edge(Rect src, Rect dst, {required bool horizontal}) {
      canvas.save();
      canvas.clipRect(dst);
      final step = run * k, length = horizontal ? dst.width : dst.height;
      for (var i = 0; i * step < length; i++) {
        canvas.save();
        if (horizontal) {
          canvas.translate(dst.left + i * step + (i.isOdd ? step : 0), dst.top);
          if (i.isOdd) canvas.scale(-1, 1);
          canvas.drawImageRect(frame, src, Rect.fromLTWH(0, 0, step, dst.height), p);
        } else {
          canvas.translate(dst.left, dst.top + i * step + (i.isOdd ? step : 0));
          if (i.isOdd) canvas.scale(1, -1);
          canvas.drawImageRect(frame, src, Rect.fromLTWH(0, 0, dst.width, step), p);
        }
        canvas.restore();
      }
      canvas.restore();
    }

    edge(
      const Rect.fromLTWH(corner, 0, run, band),
      Rect.fromLTRB(o.left + c, o.top, o.right - c, o.top + d),
      horizontal: true,
    );
    edge(
      const Rect.fromLTWH(corner, px - band, run, band),
      Rect.fromLTRB(o.left + c, o.bottom - d, o.right - c, o.bottom),
      horizontal: true,
    );
    edge(
      const Rect.fromLTWH(0, corner, band, run),
      Rect.fromLTRB(o.left, o.top + c, o.left + d, o.bottom - c),
      horizontal: false,
    );
    edge(
      const Rect.fromLTWH(px - band, corner, band, run),
      Rect.fromLTRB(o.right - d, o.top + c, o.right, o.bottom - c),
      horizontal: false,
    );
    for (final (sx, sy, dx, dy) in [
      (0.0, 0.0, o.left, o.top),
      (px - corner, 0.0, o.right - c, o.top),
      (0.0, px - corner, o.left, o.bottom - c),
      (px - corner, px - corner, o.right - c, o.bottom - c),
    ]) {
      canvas.drawImageRect(frame, Rect.fromLTWH(sx, sy, corner, corner), Rect.fromLTWH(dx, dy, c, c), p);
    }
  }
}
