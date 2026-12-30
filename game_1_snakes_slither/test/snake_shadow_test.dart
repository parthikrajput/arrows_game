// The cheap snake shadow must look like the soft blur it replaces.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/ui/board/snake_painter.dart';

const _side = 400, _scale = 8.0;

/// The same shadow painted with a real blur.
void blurred(ui.Canvas canvas, SnakeShape s, double lift) {
  final p = ui.Paint()
    ..color = ui.Color.lerp(const ui.Color(0x9E2A1D0A), const ui.Color(0x802A1D0A), lift)!
    ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, .35 + .35 * lift);
  final o = ui.Offset(.55 + 1.15 * lift, .7 + 1.4 * lift);
  canvas.drawPath(s.outline().shift(o), p);
  canvas.save();
  canvas.translate(s.headAt.dx * 10 + o.dx, s.headAt.dy * 10 + o.dy);
  canvas.rotate(math.atan2(s.dir.dy, s.dir.dx));
  canvas.drawOval(const ui.Rect.fromLTRB(-2.6, -1.75, 3, 1.75), p);
  canvas.restore();
}

Future<Uint8List> _alpha(void Function(ui.Canvas) paint) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..scale(_scale);
  paint(canvas);
  final img = await rec.endRecording().toImage(_side, _side);
  final px = (await img.toByteData())!.buffer.asUint8List();
  return Uint8List.fromList([for (var i = 3; i < px.length; i += 4) px[i]]);
}

void main() {
  const bodies = {
    'straight': [ui.Offset(35, 15), ui.Offset(25, 15), ui.Offset(15, 15)],
    'bent': [ui.Offset(35, 15), ui.Offset(35, 25), ui.Offset(25, 25), ui.Offset(15, 25), ui.Offset(15, 35)],
    'short': [ui.Offset(25, 25), ui.Offset(15, 25)],
  };
  for (final MapEntry(key: name, value: cells) in bodies.entries) {
    for (final lift in [0.0, .3, 1.0]) {
      testWidgets('$name snake, lift $lift: same shadow as a blur', (t) async {
        await t.runAsync(() async {
          final s = SnakeShape.of(cells, const ui.Offset(1, 0), id: 1);
          final want = await _alpha((c) => blurred(c, s, lift));
          final got = await _alpha((c) => paintSnakeShadow(c, s, lift: lift));
          var sum = 0, worst = 0, seen = 0, where = 0;
          for (var i = 0; i < want.length; i++) {
            if (want[i] == 0 && got[i] == 0) continue;
            final d = (want[i] - got[i]).abs();
            seen++;
            sum += d;
            if (d > worst) (worst, where) = (d, i);
          }
          expect(want.reduce(math.max), greaterThan(80));
          printOnFailure(
            'mean ${sum / seen}, worst $worst of 255 at ${where % _side / _scale}, ${where ~/ _side / _scale}',
          );
          expect(sum / seen, lessThan(8));
          expect(worst, lessThan(75));
        });
      });
    }
  }
}
