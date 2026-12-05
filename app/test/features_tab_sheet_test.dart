import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'characters_fixtures.dart';

void main() {
  testWidgets('size, senses, item effects and notices moved to Features', (tester) async {
    final json = makeCharacterJson(
      status: 'Active',
      itemEffects: [
        {'itemName': 'Guantes ágiles', 'kind': 'AbilityBonus', 'target': 'dex', 'value': 3},
      ],
      breathWeapon: {
        'name': 'Aliento',
        'damageType': 'fire',
        'dice': '2d6',
        'saveAbility': 'dex',
        'area': 'cone',
        'dc': 13,
      },
      sheetExtra: {
        'size': 'Medium',
        'senses': {
          'darkvision': {'value': 60},
        },
      },
      invalidChoices: [
        {
          'kind': 'content',
          'reason': 'content-changed',
          'level': 1,
          'classIndex': 'fighter',
          'key': 'fighting-style',
          'name': 'Estilo de ejemplo',
          'optionIndex': 'estilo-ejemplo',
          'optionName': 'Estilo de ejemplo',
        },
      ],
    )..addAll({'heightInches': 67, 'weightPounds': 165});
    await pumpCharactersApp(
      tester,
      characters: FakeCharactersRepository(characters: [json]),
      location: '/characters/ch1',
    );
    tester.view.physicalSize = const Size(800, 4000);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('features-size')), findsNothing);
    await openDetailTab(tester, 'tab-traits');
    for (final key in [
      'invalid-choices-notice',
      'features-height-weight',
      'features-size',
      'senses',
      'breath-weapon',
      'item-effect-0',
    ]) {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    expect(find.text('Guantes ágiles: +3 Dexterity'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
