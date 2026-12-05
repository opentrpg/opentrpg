import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_preferences.dart';
import '../../../core/storage/user_preferences.dart';

String todoSeenKey(String campaignId) => 'todoSeen:$campaignId';

const todoFoldedKey = 'todoFolded';

class TodoSeen extends Notifier<Set<String>> {
  TodoSeen(this.campaignId);

  final String campaignId;

  String get _key => ref.read(userPreferenceKeyProvider(todoSeenKey(campaignId)));

  @override
  Set<String> build() =>
      (ref.read(localPreferencesProvider)?.getStringList(_key) ?? const []).toSet();

  void markSeen(String key) {
    if (state.contains(key)) return;
    _store({...state, key});
  }

  void retain(Iterable<String> present) {
    final kept = state.intersection(present.toSet());
    if (kept.length != state.length) _store(kept);
  }

  void _store(Set<String> next) {
    state = next;
    ref.read(localPreferencesProvider)?.setStringList(_key, next.toList()).ignore();
  }
}

final todoSeenProvider = NotifierProvider.family<TodoSeen, Set<String>, String>(TodoSeen.new);

class TodoFolded extends Notifier<bool> {
  @override
  bool build() => ref.read(localPreferencesProvider)?.getBool(todoFoldedKey) ?? false;

  void toggle() {
    state = !state;
    ref.read(localPreferencesProvider)?.setBool(todoFoldedKey, state).ignore();
  }
}

final todoFoldedProvider = NotifierProvider<TodoFolded, bool>(TodoFolded.new);
