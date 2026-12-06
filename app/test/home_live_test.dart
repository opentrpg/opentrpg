import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

void main() {
  testWidgets('with no campaign open the list follows a rename made elsewhere', (tester) async {
    final hub = FakeRealtimeHub();
    final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign()]);
    await pumpRealApp(
      tester,
      location: '/',
      realtime: hub,
      fakes: AppFakes(campaigns: campaigns),
    );

    expect(hub.followsUser, isTrue);
    expect(hub.connects, isEmpty);
    expect(find.text('La Mina Perdida'), findsOneWidget);

    campaigns.campaigns[0] = makeCampaign(name: 'Costa de Ámbar');
    hub.emitJson({'type': 'campaign.updated', 'campaignId': 'c1'});
    await tester.pumpAndSettle();

    expect(find.text('Costa de Ámbar'), findsOneWidget);
  });

  testWidgets('an invitation and a removal appear without refreshing', (tester) async {
    final hub = FakeRealtimeHub();
    final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign()]);
    await pumpRealApp(
      tester,
      location: '/',
      realtime: hub,
      fakes: AppFakes(campaigns: campaigns),
    );

    campaigns.pendingInvitations.add(
      MyInvitation(
        id: 'i1',
        campaignId: 'c9',
        campaignName: 'Torre del Eco',
        role: CampaignRole.player,
        invitedByDisplayName: 'Ana',
        createdAt: DateTime.utc(2026),
      ),
    );
    hub.emitJson({'type': 'invitation.received', 'campaignId': 'c9', 'entityId': 'i1'});
    await tester.pumpAndSettle();
    expect(find.textContaining('Torre del Eco'), findsOneWidget);

    campaigns.campaigns.clear();
    hub.emitJson({'type': 'membership.removed', 'campaignId': 'c1'});
    await tester.pumpAndSettle();
    expect(find.text('La Mina Perdida'), findsNothing);
  });

  testWidgets('a reconnection reloads the list', (tester) async {
    final hub = FakeRealtimeHub();
    final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign()]);
    await pumpRealApp(
      tester,
      location: '/',
      realtime: hub,
      fakes: AppFakes(campaigns: campaigns),
    );

    hub.setStatus(RealtimeStatus.reconnecting);
    await tester.pump();
    campaigns.campaigns[0] = makeCampaign(name: 'Costa de Ámbar');
    hub.setStatus(RealtimeStatus.connected);
    await tester.pumpAndSettle();

    expect(find.text('Costa de Ámbar'), findsOneWidget);
  });
}
