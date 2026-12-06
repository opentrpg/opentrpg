import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _roots = ['packages/core/lib', 'packages/dnd5e/lib', 'lib', '../desktop/lib'];

const _gestures = ['RefreshIndicator', 'onRefresh:'];

void main() {
  test('no screen has a manual refresh gesture: views follow the server by themselves', () {
    final offenders = [
      for (final root in _roots)
        for (final entity in Directory(root).listSync(recursive: true))
          if (entity is File && entity.path.endsWith('.dart'))
            for (final gesture in _gestures)
              if (entity.readAsStringSync().contains(gesture)) '${entity.path}: $gesture',
    ];

    expect(offenders, isEmpty);
  });
}
