import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

class _CountingCampaigns extends FakeCampaignsRepository {
  _CountingCampaigns() : super(campaigns: [makeCampaign(myRole: CampaignRole.player)]);

  int detailReads = 0;

  @override
  Future<CampaignDetail> get(String id) {
    detailReads++;
    return super.get(id);
  }

  @override
  Future<List<Member>> members(String id) {
    detailReads++;
    return super.members(id);
  }
}

void main() {
  group('stale-screens audit', () {
    testWidgets('a sync gap reloads the campaign members and name it may have missed', (
      tester,
    ) async {
      final campaigns = _CountingCampaigns();
      final hub = FakeRealtimeHub();
      await pumpRealApp(
        tester,
        location: '/campaigns/c1/player',
        realtime: hub,
        fakes: AppFakes(campaigns: campaigns),
      );
      final before = campaigns.detailReads;

      hub.emit(const SyncGap(campaignId: 'c1'));
      await tester.pumpAndSettle();

      expect(campaigns.detailReads, greaterThan(before));
    });
  }, skip: 'stale-screens audit: SH-gap-members');
}
