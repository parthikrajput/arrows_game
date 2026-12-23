import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/services/cloud_save_service.dart';
import 'package:snakes_slither/state/account_cubit.dart';

class FakeCloud implements CloudBackend {
  FakeCloud({this.result = const LinkResult(LinkOutcome.linked), this.isLinked = false});
  LinkResult result;
  bool isLinked;
  final saved = <CloudSave>[];
  var links = 0;

  @override
  bool get available => true;
  @override
  bool get linked => isLinked;
  @override
  Future<LinkResult> link({required bool silent}) async {
    links++;
    if (result.outcome == LinkOutcome.linked || result.outcome == LinkOutcome.conflict) isLinked = true;
    return result;
  }

  @override
  Future<bool> save(CloudSave save) async {
    saved.add(save);
    return true;
  }
}

Future<SaveStore> _store() => SaveStore.at(Directory.systemTemp.createTempSync('account').path);

void main() {
  late SaveStore store;
  var now = DateTime(2026, 12, 23, 10);
  var restored = 0;

  AccountCubit cubit(FakeCloud cloud, {bool allowed = true}) => AccountCubit(
    store,
    cloud,
    allowed: () => allowed,
    onRestored: () async => restored++,
    now: () => now,
  );

  setUp(() async {
    store = await _store();
    restored = 0;
    now = DateTime(2026, 12, 23, 10);
    await store.write('progress', {
      'highestCleared': 12,
      'bestStars': {'1': 3, '2': 2},
    });
    await store.write('wallet', {'coins': 450});
    await store.write('compliance', {'ageGateDone': true, 'underAge': false});
    await store.write('settings', {'sound': false});
  });

  test('linking uploads only the save sections that follow the player', () async {
    final cloud = FakeCloud();
    final a = cubit(cloud);
    a.refreshAvailability();
    await a.link();
    expect(a.state.linked, isTrue);
    expect(cloud.saved, hasLength(1));
    final up = cloud.saved.single;
    expect(up.sections.keys, containsAll(['progress', 'wallet']));
    expect(up.sections.keys, isNot(contains('compliance')), reason: 'the age answer stays on the device');
    expect(up.sections.keys, isNot(contains('settings')));
    expect(up.highestCleared, 12);
    expect(up.coins, 450);
  });

  test('a child never gets the link', () async {
    final cloud = FakeCloud();
    final a = cubit(cloud, allowed: false);
    await a.start();
    await a.link();
    expect(a.state.available, isFalse);
    expect(cloud.links, 0);
  });

  test('cloud save found: the player chooses, and "keep cloud" restores it', () async {
    final remote = CloudSave(
      sections: {
        'progress': {'highestCleared': 80},
        'wallet': {'coins': 9000},
      },
      highestCleared: 80,
      coins: 9000,
    );
    final a = cubit(FakeCloud(result: LinkResult(LinkOutcome.conflict, remote)));
    a.refreshAvailability();
    await a.link();
    expect(a.state.conflict, remote, reason: 'device has progress, so nothing is replaced without asking');
    expect(restored, 0);

    await a.resolveConflict(keepCloud: true);
    expect(a.state.conflict, isNull);
    expect(store.read('progress')!['highestCleared'], 80);
    expect(store.read('wallet')!['coins'], 9000);
    expect(store.read('settings')!['sound'], false, reason: 'device-only sections are untouched');
    expect(restored, 1);
  });

  test('"keep this device" overwrites the cloud save with the device save', () async {
    final cloud = FakeCloud(
      result: const LinkResult(LinkOutcome.conflict, CloudSave(sections: {}, highestCleared: 80)),
    );
    final a = cubit(cloud);
    a.refreshAvailability();
    await a.link();
    await a.resolveConflict(keepCloud: false);
    expect(store.read('progress')!['highestCleared'], 12);
    expect(cloud.saved.single.highestCleared, 12);
    expect(restored, 0);
  });

  test('a fresh install restores the cloud save without asking', () async {
    await store.write('progress', {'highestCleared': 0});
    final remote = CloudSave(
      sections: {
        'progress': {'highestCleared': 40},
      },
      highestCleared: 40,
    );
    final a = cubit(FakeCloud(result: LinkResult(LinkOutcome.conflict, remote)));
    await a.start();
    expect(a.state.conflict, isNull);
    expect(store.read('progress')!['highestCleared'], 40);
    expect(restored, 1);
  });

  test('fresh install: answering the age question after launch still restores the cloud save', () async {
    await store.write('progress', {'highestCleared': 0});
    var adult = false;
    final remote = CloudSave(
      sections: {
        'progress': {'highestCleared': 40},
      },
      highestCleared: 40,
    );
    final cloud = FakeCloud(result: LinkResult(LinkOutcome.conflict, remote));
    final a = AccountCubit(store, cloud, allowed: () => adult, onRestored: () async => restored++, now: () => now);
    await a.start();
    expect(cloud.links, 0, reason: 'before the age question nothing signs in');
    adult = true;
    a.refreshAvailability();
    for (var i = 0; i < 100 && restored == 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(cloud.links, 1);
    expect(store.read('progress')!['highestCleared'], 40);
    expect(restored, 1);
  });

  test('a cancelled quiet link shows nothing; a failed tap says try again', () async {
    final cloud = FakeCloud(result: const LinkResult(LinkOutcome.cancelled));
    final a = cubit(cloud);
    await a.start();
    expect(a.state.linked, isFalse);
    expect(a.state.linkFailed, isFalse);
    cloud.result = const LinkResult(LinkOutcome.failed);
    await a.link();
    expect(a.state.linkFailed, isTrue);
  });

  test('backups are spaced out while playing and sent on pause', () async {
    final cloud = FakeCloud(isLinked: true);
    final a = cubit(cloud);
    await a.start();
    expect(a.state.linked, isTrue);
    await a.backup();
    expect(cloud.saved, hasLength(1));
    now = now.add(const Duration(seconds: 5));
    await a.backup();
    expect(cloud.saved, hasLength(1), reason: 'within the gap');
    await a.flush();
    expect(cloud.saved, hasLength(2), reason: 'going to the background sends the pending change');
    await a.flush();
    expect(cloud.saved, hasLength(2), reason: 'nothing new to send');
    await a.close();
  });

  test('cloud save document round-trips', () {
    const save = CloudSave(
      sections: {
        'progress': {
          'highestCleared': 3,
          'bestStars': {'1': 3},
        },
      },
      highestCleared: 3,
      totalStars: 3,
      coins: 10,
    );
    final back = CloudSave.fromDoc(save.toDoc())!;
    expect(back.sections, save.sections);
    expect(back.highestCleared, 3);
    expect(back.coins, 10);
  });
}
