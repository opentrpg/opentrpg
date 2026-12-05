import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/character_delta.dart';
import 'package:opentrpg_core/features/characters/data/character_refresh.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_controller.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_models.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_repository.dart';
import 'package:opentrpg_dnd5e/encounter/hp_change.dart';
import 'package:opentrpg_dnd5e/l10n/dnd5e_l10n.dart';
import 'package:opentrpg_dnd5e/session/data/party_repository.dart';
import 'package:opentrpg_dnd5e/session/party_controller.dart';
import 'package:opentrpg_dnd5e/session/party_models.dart';

import 'helpers/encounter_fakes.dart';
import 'helpers/party_fakes.dart';

PartyMember _member(int version, int hitPoints, {String id = 'ch1'}) => PartyMember.fromJson({
  'id': id,
  'name': id,
  'hitPointsCurrent': hitPoints,
  'hitPointsMax': 28,
  'temporaryHitPoints': 0,
  'inspirationMax': 1,
  'version': version,
});

CharacterDelta _delta(int base, int hitPoints) => CharacterDelta.tryParse({
  'version': base + 1,
  'base': base,
  'updatedAt': '2026-12-05T10:00:00Z',
  'hitPointsCurrent': hitPoints,
  'temporaryHitPoints': 0,
})!;

class _LateParty extends FakePartyRepository {
  _LateParty()
    : super(
        members: [
          _member(4, 20),
          _member(2, 15, id: 'ch2'),
        ],
      );

  @override
  Future<PartyAdjustResult> adjust(String campaignId, List<PartyAdjustment> list) async =>
      PartyAdjustResult(
        members: [
          _member(5, 18),
          _member(3, 10, id: 'ch2'),
        ],
      );
}

Combatant _combatant(int version, int hitPoints) => Combatant(
  id: 'p1',
  isCreature: false,
  name: 'ch1',
  characterId: 'ch1',
  hitPointsMax: 28,
  hitPointsCurrent: hitPoints,
  character: _member(version, hitPoints),
);

class _LateEncounter extends FakeEncounterRepository {
  _LateEncounter() : super(combatants: [_combatant(6, 11), makeCreatureCombatant()]);

  @override
  Future<Encounter> hitPoints(String campaignId, List<HitPointsChange> changes) async =>
      Encounter(combatants: [_combatant(5, 18), makeCreatureCombatant(hitPointsCurrent: 2)]);
}

void main() {
  test('a party write response keeps the members the deltas already moved past it', () async {
    final container = ProviderContainer(
      overrides: [partyRepositoryProvider.overrideWithValue(_LateParty())],
    );
    addTearDown(container.dispose);
    final party = partyControllerProvider('c1');
    container.listen(party, (_, _) {});
    await container.read(party.future);
    final feed = container.read(characterDeltaFeedProvider('c1').notifier);

    feed.publish((characterId: 'ch1', delta: _delta(4, 18)));
    feed.publish((characterId: 'ch1', delta: _delta(5, 11)));
    await container.read(party.notifier).adjust(const [
      PartyAdjustment(characterId: 'ch1', hitPointsDelta: -2),
      PartyAdjustment(characterId: 'ch2', hitPointsDelta: -5),
    ]);

    final members = container.read(party).requireValue;
    expect([for (final m in members) (m.version, m.hitPointsCurrent)], [(6, 11), (3, 10)]);
  });

  test(
    'an encounter write response keeps a character the client holds at a newer version',
    () async {
      final container = ProviderContainer(
        overrides: [encounterRepositoryProvider.overrideWithValue(_LateEncounter())],
      );
      addTearDown(container.dispose);
      final encounter = encounterControllerProvider('c1');
      container.listen(encounter, (_, _) {});
      await container.read(encounter.future);

      await container.read(encounter.notifier).applyHp(
        lookupDnd5eLocalizations(const Locale('en')),
        ['k1'],
        const HpEntry(HpChangeKind.damage, 5),
      );

      final held = container.read(encounter).requireValue;
      expect(held.byId('p1')!.hitPointsCurrent, 11);
      expect(held.byId('k1')!.hitPointsCurrent, 2);
    },
  );
}
