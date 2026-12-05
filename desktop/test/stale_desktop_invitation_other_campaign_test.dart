import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/fake_realtime_hub.dart';
import '../../app/test/helpers/fakes.dart';

class _CountingInvitations extends FakeCampaignsRepository {
  _CountingInvitations() : super(campaigns: [makeCampaign()]);

  int reads = 0;

  @override
  Future<List<MyInvitation>> myInvitations() {
    reads++;
    return super.myInvitations();
  }
}

void main() {
  group('stale-screens audit', () {
    testWidgets('an invitation to another campaign reaches the sidebar while a campaign is open', (
      tester,
    ) async {
      final campaigns = _CountingInvitations();
      final hub = FakeRealtimeHub();
      await pumpRealApp(
        tester,
        location: '/campaigns/c1',
        size: const Size(1400, 900),
        desktop: true,
        realtime: hub,
        fakes: AppFakes(campaigns: campaigns),
      );
      final before = campaigns.reads;

      hub.emit(const InvitationReceived(campaignId: 'c1', entityId: 'inv-a'));
      await tester.pumpAndSettle();
      expect(campaigns.reads, before + 1);

      campaigns.pendingInvitations.add(
        MyInvitation(
          id: 'inv-b',
          campaignId: 'c2',
          campaignName: 'Example Keep',
          role: CampaignRole.player,
          invitedByDisplayName: 'Example DM',
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      hub.emit(const InvitationReceived(campaignId: 'c2', entityId: 'inv-b'));
      await tester.pumpAndSettle();

      expect(campaigns.reads, before + 2);
    });
  }, skip: 'stale-screens audit: SH-invite-other-campaign');
}
