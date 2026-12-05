import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:opentrpg_dnd5e/ui/action_type.dart';

import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';

import 'combat_fixtures.dart';

void main() {
  test('timing and allows come from the resource json', () {
    final resource = CharacterResource.fromJson({
      'id': 'r1',
      'name': 'Relevo de ejemplo',
      'max': 1,
      'recharge': 'TurnStart',
      'timing': 'OutOfTurn',
      'allows': ['OwnAction', 'AllyAction', 'Other'],
    });
    expect(resource.timing, ResourceTiming.outOfTurn);
    expect(resource.allows, [ResourceAllowance.ownAction, ResourceAllowance.allyAction]);
    expect(CharacterResource.fromJson({'id': 'r2', 'name': 'X'}).timing, ResourceTiming.any);
    expect(
      [
        for (final t in ['Action', 'BonusAction'])
          CharacterResource.fromJson({'id': 'r3', 'name': 'X', 'timing': t}).timing.apiValue,
      ],
      ['Action', 'BonusAction'],
    );
  });

  testWidgets(
    'action, bonus action, out of turn and reaction resources show their timing as the action chip',
    (tester) async {
      final repo = repoCombat(
        combat: makeCombatJson(
          resources: [
            {'id': 'r1', 'name': 'Brío de ejemplo', 'max': 2, 'used': 0, 'recharge': 'ShortRest'},
            {
              'id': 'r2',
              'name': 'Relevo de ejemplo',
              'max': 1,
              'used': 0,
              'recharge': 'RoundStart',
              'timing': 'OutOfTurn',
              'allows': ['OwnAction', 'AllyAction'],
            },
            {
              'id': 'r3',
              'name': 'Quite de ejemplo',
              'max': 1,
              'used': 0,
              'recharge': 'TurnStart',
              'timing': 'Reaction',
            },
            {
              'id': 'r4',
              'name': 'Aliento de ejemplo',
              'max': 1,
              'used': 0,
              'recharge': 'ShortRest',
              'timing': 'Action',
            },
            {
              'id': 'r5',
              'name': 'Brinco de ejemplo',
              'max': 1,
              'used': 0,
              'recharge': 'ShortRest',
              'timing': 'BonusAction',
            },
          ],
        ),
      );
      await pumpCombat(tester, characters: repo);
      await openCombatSection(tester, 'actions');

      Finder inRow(String row, String text) =>
          find.descendant(of: find.byKey(Key(row)), matching: find.text(text));
      expect(find.text('BETWEEN TURNS'), findsNothing);
      expect(inRow('resource-r2', "Another's turn"), findsOneWidget);
      expect(inRow('resource-r3', 'Reaction'), findsOneWidget);
      expect(inRow('resource-r4', 'Action'), findsOneWidget);
      expect(inRow('resource-r5', 'Bonus action'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('combat-resource-uses')),
          matching: find.byType(ActionTypeChip),
        ),
        findsNWidgets(4),
      );
      expect(find.text("Own action · Ally's action"), findsOneWidget);
      expect(find.byKey(const Key('resource-r1-timing')), findsNothing);
      expect(find.byKey(const Key('resource-r3-timing')), findsNothing);
    },
  );
}
