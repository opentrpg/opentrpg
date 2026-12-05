import 'realtime_events.dart';

class _Chain {
  int? last;
  final Set<int> outside = {};
}

class EventSequence {
  final Map<String, _Chain> _chains = {};

  void follow(String id, [Iterable<String> followed = const []]) {
    final key = id.toLowerCase();
    if (_chains.containsKey(key)) return;
    final keep = {for (final other in followed) other.toLowerCase()};
    _chains.removeWhere((other, _) => !keep.contains(other));
    _chains[key] = _Chain();
  }

  int? lastOf(String id) => _chains[id.toLowerCase()]?.last;

  void joined(String id, Object? current) {
    final chain = _chains[id.toLowerCase()];
    if (chain != null && current is num && chain.last == null) chain.last = current.toInt();
  }

  List<CampaignEvent> receive(Map<Object?, Object?> raw) {
    final event = CampaignEvent.fromJson(raw);
    final fields = {for (final e in raw.entries) '${e.key}'.toLowerCase(): e.value};
    final seq = _number(fields['seq']);
    final prev = _number(fields['prev']);
    final chain = _chains[event.campaignId.toLowerCase()];
    if (seq == null || chain == null) return [event];
    if (event is SyncGap) {
      chain.last = seq;
      return [event];
    }
    final known = chain.last;
    if (known != null && seq <= known) return const [];
    if (prev == null) return chain.outside.add(seq) ? [event] : const [];
    chain.last = seq;
    final fresh = [if (!chain.outside.contains(seq)) event];
    chain.outside.removeWhere((s) => s <= seq);
    if (known == null || prev == known) return fresh;
    return [...fresh, SyncGap(campaignId: event.campaignId, at: event.at)];
  }

  static int? _number(Object? value) => value is num ? value.toInt() : null;
}
