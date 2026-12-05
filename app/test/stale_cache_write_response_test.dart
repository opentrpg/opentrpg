import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/cache/response_cache.dart';
import 'package:opentrpg_core/features/campaigns/data/campaigns_repository.dart';

import 'helpers/offline_helpers.dart';

Map<String, dynamic> _detail(String name) => {
  ...offlineCampaignJson(name: name),
  'members': <Object?>[],
  'updatedAt': '2026-01-02T00:00:00Z',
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
  }, skip: 'stale-screens audit: SH-cache-write');
}
