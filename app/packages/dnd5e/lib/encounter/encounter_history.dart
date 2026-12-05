import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'encounter_models.dart';

typedef HitPointValues = ({int current, int temporary});

HitPointValues? hitPointValuesOf(Combatant? combatant, String? entityId) {
  if (combatant == null) return null;
  if (entityId != null) {
    final entity = combatant.entity;
    if (entity == null || entity.id != entityId) return null;
    return (current: entity.hitPointsCurrent, temporary: entity.hitPointsTemp);
  }
  return (current: combatant.hitPointsCurrent, temporary: combatant.temporaryHitPoints);
}

class EncounterUndo {
  const EncounterUndo({required this.description, required this.changes, this.after = const []});

  final String description;
  final List<HitPointsChange> changes;
  final List<HitPointValues?> after;
}

sealed class EncounterUndoResult {
  const EncounterUndoResult();
}

class EncounterUndone extends EncounterUndoResult {
  const EncounterUndone(this.description);

  final String description;
}

class EncounterUndoChangedSince extends EncounterUndoResult {
  const EncounterUndoChangedSince(this.name);

  final String name;
}

class EncounterHistory extends Notifier<List<EncounterUndo>> {
  EncounterHistory(this.campaignId);

  final String campaignId;

  static const limit = 30;

  @override
  List<EncounterUndo> build() => const [];

  void push(EncounterUndo undo) {
    final next = [...state, undo];
    state = next.length > limit ? next.sublist(next.length - limit) : next;
  }

  EncounterUndo? peek() => state.isEmpty ? null : state.last;

  void pop() {
    if (state.isNotEmpty) state = state.sublist(0, state.length - 1);
  }

  void clear() => state = const [];
}

final encounterHistoryProvider =
    NotifierProvider.family<EncounterHistory, List<EncounterUndo>, String>(EncounterHistory.new);
