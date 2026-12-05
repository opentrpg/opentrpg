import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

void main() {
  testWidgets('a rename and new settings reach the other members without reopening', (
    tester,
  ) async {
    final campaigns = FakeCampaignsRepository(
      campaigns: [makeCampaign(myRole: CampaignRole.player)],
    );
    final hub = FakeRealtimeHub();
    await pumpRealApp(
      tester,
      location: '/campaigns/c1/player',
      realtime: hub,
      fakes: AppFakes(campaigns: campaigns),
    );
    expect(find.text('La Mina Perdida'), findsWidgets);

    campaigns.campaigns[0] = campaigns.campaigns[0].copyWith(
      name: 'Costa de Ámbar',
      playersCanTakeFromStash: true,
    );
    hub.emitJson({'type': 'campaign.updated', 'campaignId': 'c1'});
    await tester.pumpAndSettle();

    expect(find.text('Costa de Ámbar'), findsWidgets);
    expect(find.text('La Mina Perdida'), findsNothing);
  });

  testWidgets('a deleted campaign sends its members home with a notice', (tester) async {
    final hub = FakeRealtimeHub();
    final router = await pumpRealApp(
      tester,
      location: '/campaigns/c1/player',
      realtime: hub,
      fakes: AppFakes(
        campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
      ),
    );

    hub.emitJson({'type': 'campaign.deleted', 'campaignId': 'c1'});
    await tester.pumpAndSettle();

    expect(locationOf(router), '/');
    expect(find.text('La Mina Perdida was deleted'), findsOneWidget);
  });
}
