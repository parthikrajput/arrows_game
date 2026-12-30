// Sound must not keep the screen drawing: a still screen costs no frames while
// the music player runs, also when it has no track.
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/services/audio_service.dart';

void main() {
  testWidgets('running music and sounds ask for no frames', (t) async {
    final messenger = t.binding.defaultBinaryMessenger;
    final calls = <String>[];
    final events = <String, MockStreamHandlerEventSink>{};
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool/music_frames_test',
    );
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (c) async {
      final id = (c.arguments as Map)['playerId'] as String;
      calls.add(c.method);
      if (c.method == 'create') {
        messenger.setMockStreamHandler(
          EventChannel('xyz.luan/audioplayers/events/$id'),
          MockStreamHandler.inline(
            onListen: (_, sink) {
              events[id] = sink;
            },
          ),
        );
      }
      if (c.method.startsWith('setSource')) {
        events[id]!.success({'event': 'audio.onPrepared', 'value': true});
      }
      return c.method == 'getCurrentPosition' ? 0 : null;
    });

    late AudioService audio;
    await t.runAsync(() async {
      audio = AudioService();
      await audio.init();
      calls.clear();
      audio.musicEnabled = true;
      await audio.play(Sfx.uiTap);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });

    // Both really run, else this would prove nothing.
    expect(calls.where((m) => m == 'resume'), hasLength(2));
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    expect(calls, isNot(contains('getCurrentPosition')));
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    audio.dispose();
  });
}
