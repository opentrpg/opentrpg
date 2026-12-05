import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/characters/models.dart';
import 'package:opentrpg_core/core/realtime/character_delta.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';
import 'package:opentrpg_dnd5e/session/dnd5e_delta_patch.dart';

import 'helpers/character_fakes.dart';

CharacterDelta _delta(int base, int hitPoints) => CharacterDelta.tryParse({
  'version': base + 1,
  'base': base,
  'updatedAt': '2026-12-05T10:00:00Z',
  'hitPointsCurrent': hitPoints,
})!;

void main() {
  group('owner sheet on a late write response', () {
    test(
      'a write response older than the deltas already applied does not roll the sheet back',
      () async {
        final json = {
          ...makeCharacterJson(status: 'Active', combat: makeCombatJson()),
          'version': 4,
          'hitPointsCurrent': 20,
        };
        final container = ProviderContainer(
          overrides: [
            ...fakeCharactersOverrides(FakeCharactersRepository(characters: [json])),
          ],
        );
        addTearDown(container.dispose);
        final sheet = characterControllerProvider('ch1');
        container.listen(sheet, (_, _) {});
        await container.read(sheet.future);
        final controller = container.read(sheet.notifier);

        controller.applyDelta(_delta(4, 18), const Dnd5eDeltaPatch());
        controller.applyDelta(_delta(5, 11), const Dnd5eDeltaPatch());
        controller.apply(CharacterDetail.fromJson({...json, 'version': 5, 'hitPointsCurrent': 18}));

        final held = container.read(sheet).requireValue.raw;
        expect((held['version'], held['hitPointsCurrent']), (6, 11));
      },
    );
  }, skip: 'stale-screens audit: D5E-02');
}
