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
      'at 412 dp in ${kind.name} the spellcasting tiles of a multiclass caster are whole',
      (tester) async {
        await _pumpStatus(tester, kind);
        for (final (index, name, dc, attack) in [
          ('fighter', 'Fighter', 'DC 12', '+4'),
          ('wizard', 'Wizard', 'DC 13', '+5'),
        ]) {
          final tile = find.byKey(Key('spellcasting-$index'));
          await tester.ensureVisible(tile);
          await tester.pumpAndSettle();
          for (final text in [
            'Spellcasting · $name · Intelligence',
            'Save against your spells',
            dc,
            'Spell attack',
            attack,
          ]) {
            final finder = find.descendant(of: tile, matching: find.text(text));
            expect(finder, findsOneWidget, reason: '$index $text');
            final paragraph = tester.renderObject<RenderParagraph>(finder);
            expect(paragraph.didExceedMaxLines, isFalse, reason: '$index $text');
            final rect = tester.getRect(finder);
            expect(tester.getRect(tile).contains(rect.bottomRight - const Offset(1, 1)), isTrue);
          }
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
