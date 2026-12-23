import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/contracts/app_info.dart';

void main() {
  test('app version matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, appVersion);
    expect(int.parse(line.split('+').last.trim()), appBuild);
  });
}
