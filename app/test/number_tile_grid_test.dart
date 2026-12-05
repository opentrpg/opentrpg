import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/ui/number_tiles.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/content_fakes.dart';

Future<void> _loadFonts() async {
  for (final (family, file) in [
    ('AtkinsonHyperlegibleNext', 'AtkinsonHyperlegibleNext.ttf'),
    ('SourceSans3', 'SourceSans3.ttf'),
    ('Cinzel', 'Cinzel.ttf'),
  ]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

Future<void> _openStatus(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('tab-combat')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('combat-tab-status')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  const tiles = [
    'combat-ac',
    'combat-initiative',
    'combat-speed',
    'combat-perception',
    'combat-proficiency',
    'combat-inspiration',
    'combat-max-hp',
  ];
  Rect rect(WidgetTester tester, String key) => tester.getRect(find.byKey(Key(key)));

  test('columns: at least 3, at most 6', () {
    expect(NumberTileGrid.columnsFor(300), 3);
    expect(NumberTileGrid.columnsFor(368), 3);
    expect(NumberTileGrid.columnsFor(568), 5);
    expect(NumberTileGrid.columnsFor(1368), 6);
  });

  for (final size in [const Size(400, 2000), const Size(1400, 2000)]) {
    testWidgets('at 1.3x and ${size.width.round()} dp no number tile overflows', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRealApp(
        tester,
        location: '/characters/ch1',
        size: size,
        fakes: AppFakes(characters: FakeCharactersRepository(characters: [makeCharacterJson()])),
        overrides: [fakeImageLoaderOverride()],
      );
      await _openStatus(tester);
      final rows = <double, int>{};
      for (final k in tiles) {
        final r = rect(tester, k);
        rows[r.top] = (rows[r.top] ?? 0) + 1;
        expect(r.width, closeTo(rect(tester, tiles.first).width, 0.5), reason: k);
      }
      expect(rows.values.first, size.width < 600 ? 3 : greaterThanOrEqualTo(4));
      expect(tester.takeException(), isNull);
    });
  }
}
