import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

void main() {
  group('stale screens', () {
    testWidgets('an invitation received inside another campaign shows on Campaigns', (
      tester,
    ) async {
      final hub = FakeRealtimeHub();
      final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign()]);
      final router = await pumpRealApp(
        tester,
        location: '/',
        realtime: hub,
        fakes: AppFakes(
          campaigns: campaigns,
          characters: FakeCharactersRepository(
            characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
          ),
        ),
      );
      expect(find.byKey(const Key('invitation-inv-c2')), findsNothing);

      router.go('/campaigns/c1/player');
      await tester.pumpAndSettle();
      expect(hub.connects, ['c1']);
      campaigns.pendingInvitations.add(
        MyInvitation(
          id: 'inv-c2',
          campaignId: 'c2',
          campaignName: 'La cripta',
          role: CampaignRole.player,
          invitedByDisplayName: 'Ana',
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      hub.emit(const InvitationReceived(campaignId: 'c2', entityId: 'inv-c2'));
      await tester.pumpAndSettle();

      router.go('/');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('invitation-inv-c2')), findsOneWidget);
    });
  }, skip: 'stale-screens audit: CORE-S3-03');
}
