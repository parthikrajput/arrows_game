// OWNER: UI agent. Home's own parts during the full launch intro: they stay
// hidden, then come in on the intro clock (spec splash-and-instant-launch §5).
import 'package:flutter/widgets.dart';

/// Time of the full intro in ms for Home; null when Home is shown as it is.
class IntroStage extends InheritedNotifier<ValueNotifier<double?>> {
  const IntroStage({super.key, required ValueNotifier<double?> clock, required super.child}) : super(notifier: clock);

  static double? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<IntroStage>()?.notifier?.value;
}

enum IntroTrack {
  /// Stone, ferns and glow come up 36 dp, 2,050–2,460 ms.
  stone,

  /// Home's Pip waits: the intro draws him until it ends.
  pip,

  /// Level and coin pills come down 18 dp, 2,120–2,420 ms.
  top,

  /// Tiles slide in from their side, 40 dp, 70 ms apart.
  left,
  right,

  /// The real button shows once the loading bar has grown into it.
  button,
}

const _out = Cubic(.2, .8, .3, 1);
const _back = Cubic(.3, 1.5, .5, 1);

double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// One part of Home that comes in with the intro.
class IntroEntrance extends StatelessWidget {
  const IntroEntrance({super.key, required this.track, this.index = 0, required this.child});
  final IntroTrack track;

  /// Place of a tile in its column, top first.
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ms = IntroStage.of(context);
    if (ms == null) return child;
    final (opacity, offset, scale) = switch (track) {
      IntroTrack.stone => () {
        final p = _out.transform(_seg(ms, 2050, 2460));
        return (p, Offset(0, 36 * (1 - p)), .94 + .06 * p);
      }(),
      IntroTrack.pip => (0.0, Offset.zero, 1.0),
      IntroTrack.top => () {
        final p = _out.transform(_seg(ms, 2120, 2420));
        return (p, Offset(0, -18 * (1 - p)), 1.0);
      }(),
      IntroTrack.left || IntroTrack.right => () {
        final s = 2160.0 + index * 70;
        final p = _back.transform(_seg(ms, s, s + 320));
        final from = track == IntroTrack.left ? -40.0 : 40.0;
        return (_seg(ms, s, s + 120), Offset(from * (1 - p), 0), 1.0);
      }(),
      IntroTrack.button => (ms >= 2330 ? 1.0 : 0.0, Offset.zero, 1.0),
    };
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: offset,
        child: scale == 1 ? child : Transform.scale(scale: scale, child: child),
      ),
    );
  }
}
