import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/characters/data/character_refresh.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';
import 'package:opentrpg_dnd5e/characters/data/level_up_controller.dart';

import 'helpers/character_fakes.dart';
import 'level_up_fixtures.dart';
import 'level_up_plans_fixtures.dart';

void main() {
  group('an own write tells the views built from the campaign characters', () {
    Future<(ProviderContainer, FakeCharactersRepository, List<Object>)> load() async {
      final characters = FakeCharactersRepository(characters: [levelUpCharacterJson()]);
      characters.levelUpPlans[''] = levelUpPlanJson();
      final container = ProviderContainer(overrides: [...fakeCharactersOverrides(characters)]);
      addTearDown(container.dispose);
      final changes = <Object>[];
      container.listen(campaignCharactersChangedProvider('c1'), (_, next) => changes.add(next));
      container.listen(characterControllerProvider('ch1'), (_, _) {});
      await container.read(characterControllerProvider('ch1').future);
      return (container, characters, changes);
    }

    test('a sheet write applied locally', () async {
      final (container, characters, changes) = await load();
      final detail = await characters.get('ch1');

      container.read(characterControllerProvider('ch1').notifier).apply(detail);
      container.read(campaignCharactersChangedProvider('c1'));

      expect(changes, hasLength(1));
    });

    test('a completed level up', () async {
      final (container, _, changes) = await load();
      final provider = levelUpControllerProvider('ch1');
      container.listen(provider, (_, _) {});
      await pumpEventQueue();
      final controller = container.read(provider.notifier)..setHitPoints('8');

      expect(await controller.submit(), isTrue);
      container.read(campaignCharactersChangedProvider('c1'));

      expect(changes, hasLength(1));
    });
  });
}
