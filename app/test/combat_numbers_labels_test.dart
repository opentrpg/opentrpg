import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';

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

Map<String, dynamic> _caster(String index, int dc, int attack) => {
  'classIndex': index,
  'ability': 'int',
  'saveDc': dc,
  'attackBonus': attack,
};

Future<void> _pumpStatus(WidgetTester tester, AppStyleKind kind) async {
  final character = makeCharacterJson(
    status: 'Active',
    classes: [
      {'classIndex': 'fighter', 'className': 'Fighter', 'level': 3},
      {'classIndex': 'wizard', 'className': 'Wizard', 'level': 2},
    ],
    spellcasting: [_caster('fighter', 12, 4), _caster('wizard', 13, 5)],
  );
  await pumpRealApp(
    tester,
    location: '/characters/ch1',
    size: const Size(412, 915),
    theme: AppTheme.dark(style: AppStyle(kind: kind)),
    fakes: AppFakes(characters: FakeCharactersRepository(characters: [character])),
    overrides: [fakeImageLoaderOverride()],
  );
  await tester.tap(find.byKey(const Key('tab-combat')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('combat-tab-status')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  for (final kind in AppStyleKind.values) {
    testWidgets(
      'at 412 dp in ${kind.name} the spell labels are whole and inspiration fits one row',
      (tester) async {
        await _pumpStatus(tester, kind);
        for (final (tile, label) in [
          ('combat-spell-attack', 'Spell attack (melee and ranged)'),
          ('combat-spell-dc', 'Spell save DC'),
        ]) {
          for (final (index, name) in [('fighter', 'Fighter'), ('wizard', 'Wizard')]) {
            final key = find.byKey(Key('$tile-$index'));
            await tester.ensureVisible(key);
            await tester.pumpAndSettle();
            for (final text in [label, name]) {
              final finder = find.descendant(of: key, matching: find.text(text));
              expect(finder, findsOneWidget, reason: '$tile-$index $text');
              final paragraph = tester.renderObject<RenderParagraph>(finder);
              expect(paragraph.didExceedMaxLines, isFalse, reason: '$tile-$index $text');
              final rect = tester.getRect(finder);
              expect(tester.getRect(key).contains(rect.bottomRight - const Offset(1, 1)), isTrue);
            }
          }
        }
        final tile = find.byKey(const Key('combat-inspiration'));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        final footer = [
          for (final k in ['inspiration-minus', 'inspiration-spend', 'inspiration-plus'])
            tester.getRect(find.byKey(Key(k))),
        ];
        expect({for (final r in footer) r.center.dy.round()}.length, 1);
        for (final r in footer) {
          expect(tester.getRect(tile).contains(r.center), isTrue);
        }
        final attack = tester.getRect(find.byKey(const Key('combat-spell-attack-fighter')));
        final dc = tester.getRect(find.byKey(const Key('combat-spell-dc-fighter')));
        expect(attack.top, dc.top);
        expect(attack.height, dc.height);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
