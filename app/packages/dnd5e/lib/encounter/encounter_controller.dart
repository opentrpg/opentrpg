import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opentrpg_core/features/characters/data/character_refresh.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';

import '../l10n/dnd5e_l10n.dart';
import '../session/party_controller.dart';
import 'encounter_history.dart';
import 'encounter_models.dart';
import 'encounter_repository.dart';
import 'hp_change.dart';

export 'encounter_history.dart';

Duration? _noRetry(int retryCount, Object error) => null;

class EncounterController extends AsyncNotifier<Encounter> {
  EncounterController(this.campaignId);

  final String campaignId;

  EncounterRepository get _repository => ref.read(encounterRepositoryProvider);

  @override
  Future<Encounter> build() {
    ref.watch(campaignCharactersChangedProvider(campaignId));
    ref.listen(characterDeltaFeedProvider(campaignId), (_, _) => ref.invalidateSelf());
    return _repository.get(campaignId);
  }

  Encounter get _current => state.value ?? const Encounter();

  Future<void> _write(Future<Encounter> Function() action) async {
    state = AsyncData(_newest(await action()));
  }

  Encounter _newest(Encounter fresh) => Encounter(
    round: fresh.round,
    activeCombatantId: fresh.activeCombatantId,
    combatants: [
      for (final c in fresh.combatants)
        if (_current.byId(c.id) case final h? when _version(h) > _version(c)) h else c,
    ],
  );

  static int _version(Combatant c) => c.character?.version ?? 0;

  Future<void> addCreature(String index, {int count = 1}) =>
      _write(() => _repository.add(campaignId, creatureIndex: index, count: count));

  Future<void> addParty() => _write(() => _repository.add(campaignId, party: true));

  Future<void> addCharacters(List<String> characterIds) =>
      _write(() => _repository.add(campaignId, characterIds: characterIds));

  Future<void> addCharacter(String characterId) =>
      _write(() => _repository.add(campaignId, characterId: characterId));

  Future<void> rename(String combatantId, String name) =>
      _write(() => _repository.update(campaignId, combatantId, name: name));

  Future<void> setInitiative(String combatantId, int? initiative) => _write(
    () => _repository.update(
      campaignId,
      combatantId,
      initiative: initiative,
      clearInitiative: initiative == null,
    ),
  );

  Future<void> setAttitude(String combatantId, Attitude attitude) =>
      _write(() => _repository.update(campaignId, combatantId, attitude: attitude));

  Future<void> setPortrait(String combatantId, String? fileId) => _write(
    () => _repository.update(
      campaignId,
      combatantId,
      portraitFileId: fileId,
      clearPortrait: fileId == null,
    ),
  );

  Future<void> remove(String combatantId) =>
      _write(() => _repository.remove(campaignId, combatantId));

  Future<void> nextTurn() => _write(() => _repository.turn(campaignId, next: true));

  Future<void> previousTurn() => _write(() => _repository.turn(campaignId, next: false));

  Future<void> end() async {
    await _write(() => _repository.end(campaignId));
    ref.read(encounterHistoryProvider(campaignId).notifier).clear();
  }

  Future<void> clear() async {
    await _write(() => _repository.clear(campaignId));
    ref.read(encounterHistoryProvider(campaignId).notifier).clear();
  }

  Future<String> applyHp(
    Dnd5eLocalizations l,
    List<String> combatantIds,
    HpEntry entry, {
    bool toEntity = false,
  }) async {
    final before = [for (final id in combatantIds) ?_current.byId(id)];
    if (before.isEmpty) return '';
    final entity = toEntity && before.length == 1 ? before.single.entity : null;
    final changes = [
      for (final c in before)
        HitPointsChange(
          combatantId: c.id,
          delta: switch (entry.kind) {
            HpChangeKind.damage => -entry.amount,
            HpChangeKind.heal => entry.amount,
            HpChangeKind.temporary => null,
          },
          grantTemporary: entry.kind == HpChangeKind.temporary ? entry.amount : null,
          entityId: entity?.id,
        ),
    ];
    await _write(() => _repository.hitPoints(campaignId, changes));
    _refreshSheets(before);
    final description = describeHpEntry(
      l,
      entry,
      entity?.name ?? before.singleOrNull?.displayName ?? l.encounterCombatantsCount(before.length),
    );
    ref
        .read(encounterHistoryProvider(campaignId).notifier)
        .push(
          EncounterUndo(
            description: description,
            changes: [
              for (final c in before)
                HitPointsChange(
                  combatantId: c.id,
                  setCurrent: entity?.hitPointsCurrent ?? c.hitPointsCurrent,
                  setTemporary: entity?.hitPointsTemp ?? c.temporaryHitPoints,
                  entityId: entity?.id,
                ),
            ],
            after: [for (final c in before) hitPointValuesOf(_current.byId(c.id), entity?.id)],
          ),
        );
    return description;
  }

  Future<EncounterUndoResult?> undo() async {
    final history = ref.read(encounterHistoryProvider(campaignId).notifier);
    final last = history.peek();
    if (last == null) return null;
    final present = <HitPointsChange>[];
    for (final (i, change) in last.changes.indexed) {
      final combatant = _current.byId(change.combatantId);
      if (combatant == null) continue;
      final expected = i < last.after.length ? last.after[i] : null;
      if (expected != null && hitPointValuesOf(combatant, change.entityId) != expected) {
        history.pop();
        final entity = change.entityId == null ? null : combatant.entity;
        return EncounterUndoChangedSince(entity?.name ?? combatant.displayName);
      }
      present.add(change);
    }
    if (present.isNotEmpty) {
      await _write(() => _repository.hitPoints(campaignId, present));
      _refreshSheets([for (final change in present) ?_current.byId(change.combatantId)]);
    }
    history.pop();
    return EncounterUndone(last.description);
  }

  void _refreshSheets(List<Combatant> touched) {
    if (!touched.any((c) => c.isCharacter)) return;
    ref.invalidate(characterControllerProvider);
    ref.invalidate(campaignCharactersControllerProvider(campaignId));
    ref.invalidate(partyControllerProvider(campaignId));
  }
}

final encounterControllerProvider = AsyncNotifierProvider.autoDispose
    .family<EncounterController, Encounter, String>(EncounterController.new, retry: _noRetry);

String describeHpEntry(Dnd5eLocalizations l, HpEntry entry, String who) => switch (entry.kind) {
  HpChangeKind.damage => l.hpBlockDescribeDamage(entry.amount, who),
  HpChangeKind.heal => l.hpBlockDescribeHeal(entry.amount, who),
  HpChangeKind.temporary => l.hpBlockDescribeTemporary(entry.amount, who),
};
