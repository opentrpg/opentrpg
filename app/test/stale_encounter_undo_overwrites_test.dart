import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_controller.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_models.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_repository.dart';
import 'package:opentrpg_dnd5e/encounter/hp_change.dart';
import 'package:opentrpg_dnd5e/l10n/dnd5e_l10n.dart';

import 'helpers/encounter_fakes.dart';

void main() {
  test('undoing damage on a character keeps the hit points its player changed since', () async {
    final repository = FakeEncounterRepository(combatants: [makeCharacterCombatant()]);
    final container = ProviderContainer(
      overrides: [encounterRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final provider = encounterControllerProvider('c1');
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final controller = container.read(provider.notifier);

    await controller.applyHp(lookupDnd5eLocalizations(const Locale('en')), [
      'p1',
    ], const HpEntry(HpChangeKind.damage, 5));
    await repository.hitPoints('c1', [const HitPointsChange(combatantId: 'p1', delta: -3)]);
    container.invalidate(provider);
    await container.read(provider.future);
    expect(container.read(provider).requireValue.byId('p1')!.hitPointsCurrent, 12);

    final result = await controller.undo();

    expect(container.read(provider).requireValue.byId('p1')!.hitPointsCurrent, 12);
    expect((result as EncounterUndoChangedSince).name, 'Mirela');
    expect(repository.hitPointCalls, hasLength(2));
    expect(container.read(encounterHistoryProvider('c1')), isEmpty);
  });
}
