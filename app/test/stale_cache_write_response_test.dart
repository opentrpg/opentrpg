import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/cache/response_cache.dart';
import 'package:opentrpg_core/core/realtime/character_delta.dart';
import 'package:opentrpg_core/features/campaigns/data/campaigns_repository.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';
import 'package:opentrpg_core/features/characters/data/characters_repository.dart';
import 'package:opentrpg_core/features/session/data/stash_repository.dart';
import 'package:opentrpg_dnd5e/session/dnd5e_delta_patch.dart';

import 'helpers/character_fakes.dart';
import 'helpers/offline_helpers.dart';

Map<String, dynamic> _detail(String name) => {
  ...offlineCampaignJson(name: name),
  'members': <Object?>[],
  'updatedAt': '2026-01-02T00:00:00Z',
};

Map<String, dynamic> _stash(int money) => {
  'campaignId': 'c1',
  'money': money,
  'items': <Object?>[],
};

Map<String, dynamic> _character({int hp = 12, String name = 'Thorin'}) => {
  ...makeCharacterJson(name: name, status: 'Active', combat: makeCombatJson()),
  'version': 4,
  'hitPointsCurrent': hp,
};

void main() {
  test('offline, the campaign shows the name saved by the last write, not the last read', () async {
    final adapter = ScriptedAdapter()..body = _detail('Old name');
    final repository = CampaignsRepository(offlineClient(adapter, InMemoryResponseCache()));

    expect((await repository.get('c1')).name, 'Old name');
    adapter.body = _detail('New name');
    expect((await repository.update('c1', name: 'New name')).name, 'New name');

    adapter.offline = true;
    expect((await repository.get('c1')).name, 'New name');
  });

  test('offline, the stash shows the money of the last write', () async {
    final adapter = ScriptedAdapter()..body = _stash(10);
    final repository = StashRepository(offlineClient(adapter, InMemoryResponseCache()));

    await repository.get('c1');
    adapter.body = _stash(25);
    await repository.adjustMoney('c1', 15);

    adapter.offline = true;
    expect((await repository.get('c1')).money, 25);
  });

  group('character sheet', () {
    late ScriptedAdapter adapter;
    late CharactersRepository repository;
    late ProviderContainer container;

    setUp(() async {
      adapter = ScriptedAdapter()..body = _character();
      repository = CharactersRepository(offlineClient(adapter, InMemoryResponseCache()));
      container = ProviderContainer(
        overrides: [charactersRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(characterControllerProvider('ch1'), (_, _) {});
      await container.read(characterControllerProvider('ch1').future);
    });

    test('offline, it shows what the last write answered', () async {
      final written = await CharactersRepository(
        offlineClient(
          ScriptedAdapter()..body = _character(name: 'Thorin II'),
          InMemoryResponseCache(),
        ),
      ).get('ch1');
      container.read(characterControllerProvider('ch1').notifier).apply(written);
      await offlineSettle();

      adapter.offline = true;
      expect((await repository.get('ch1')).name, 'Thorin II');
    });

    test('offline, it keeps the hit points of a tracking delta', () async {
      final delta = CharacterDelta.tryParse({
        'version': 5,
        'base': 4,
        'updatedAt': '2026-12-04T10:00:00Z',
        'hitPointsCurrent': 3,
      })!;
      final notifier = container.read(characterControllerProvider('ch1').notifier);
      expect(notifier.applyDelta(delta, const Dnd5eDeltaPatch()), isTrue);
      await offlineSettle();

      adapter.offline = true;
      expect((await repository.get('ch1')).raw['hitPointsCurrent'], 3);
    });
  });
}
