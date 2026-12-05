import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/activity/activity_repository.dart';
import 'package:opentrpg_core/features/dice/data/dice_controller.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_repository.dart';

import 'helpers/dice_helpers.dart';
import 'helpers/encounter_fakes.dart';
import 'player_session_fixtures.dart';

void main() {
  testWidgets('a player rolls their initiative from My session in one step', (tester) async {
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
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('own-initiative-card'))),
    );

    expect(find.text('Thorin: roll, or type your total (d20 +3).'), findsOneWidget);
    await tester.tap(find.byKey(const Key('own-initiative-roll')));
    await tester.pumpAndSettle();

    final entry = container.read(diceControllerProvider).history.first;
    expect((entry.expression, entry.total, entry.label), ('1d20+3', 15, 'Initiative'));
    final logged = fakes.activity.entries.single;
    expect(
      (logged.kind, logged.title, logged.characterId),
      (ActivityKind.roll, 'Initiative', 'ch1'),
    );
    expect(repository.combatants.firstWhere((c) => c.id == 'thorin').initiative, 15);
    expect(find.byKey(const Key('own-initiative-card')), findsNothing);
  });

  testWidgets('a negative bonus is rolled as d20 minus the bonus', (tester) async {
    final repository = FakeEncounterRepository(
      combatants: [
        makeCreatureCombatant(id: 'g1', initiative: 14),
        makeCharacterCombatant(id: 'thorin', characterId: 'ch1', name: 'Thorin', bonus: -1),
      ],
    )..ownCharacterIds.add('ch1');
    await pumpPlayerSession(
      tester,
      overrides: [
        encounterRepositoryProvider.overrideWithValue(repository),
        diceRandomProvider.overrideWithValue(SequenceRandom.always(1)),
      ],
    );

    await tester.tap(find.byKey(const Key('own-initiative-roll')));
    await tester.pumpAndSettle();

    expect(repository.combatants.firstWhere((c) => c.id == 'thorin').initiative, 0);
    expect(find.byKey(const Key('own-initiative-card')), findsNothing);
  });
}
