import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/activity/activity_repository.dart';
import 'package:opentrpg_core/features/dice/data/dice_controller.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_repository.dart';

import 'helpers/app_pump_fakes.dart';
import 'helpers/character_fakes.dart';
import 'helpers/dice_helpers.dart';
import 'helpers/encounter_fakes.dart';
import 'player_session_fixtures.dart';

List<ActivityEntry> _rolls(AppFakes fakes) => [
  for (final entry in fakes.activity.entries)
    if (entry.kind == ActivityKind.roll && entry.characterId == 'ch1') entry,
];

Future<void> _tapVisible(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('My session › Combat rolls reach the campaign roll feed once', () {
    testWidgets('an attack roll', (tester) async {
      final fakes = await pumpPlayerSession(
        tester,
        overrides: [diceRandomProvider.overrideWithValue(SequenceRandom.always(14))],
      );

      await _tapVisible(tester, 'attack-roll-0');

      expect(_rolls(fakes).map((e) => e.title), ['Attack: Longsword']);
    });

    testWidgets('a death-save roll', (tester) async {
      final fakes = await pumpPlayerSession(
        tester,
        characters: [
          makeCharacterJson(
            status: 'Active',
            hitPointsCurrent: 0,
            temporaryHitPoints: 0,
            combat: makeCombatJson(),
          ),
        ],
        overrides: [diceRandomProvider.overrideWithValue(SequenceRandom.always(14))],
      );

      await _tapVisible(tester, 'roll-death-save');

      expect(_rolls(fakes).map((e) => e.title), ['Death saving throw']);
    });

    testWidgets('the initiative card roll', (tester) async {
      final repository = FakeEncounterRepository(
        combatants: [
          makeCreatureCombatant(id: 'g1', initiative: 14),
          makeCharacterCombatant(id: 'thorin', characterId: 'ch1', name: 'Thorin', bonus: 3),
        ],
      )..ownCharacterIds.add('ch1');
      final fakes = await pumpPlayerSession(
        tester,
        overrides: [
          encounterRepositoryProvider.overrideWithValue(repository),
          diceRandomProvider.overrideWithValue(SequenceRandom.always(12)),
        ],
      );

      await _tapVisible(tester, 'own-initiative-roll');

      expect(_rolls(fakes).map((e) => e.title), ['Initiative']);
    });
  });
}
