import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_dnd5e/session/level_grant.dart';

import 'campaign_modes_fixtures.dart';
import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/party_fakes.dart';

void main() {
  group('DM table level grants', () {
    Future<FakePartyRepository> pumpTable(WidgetTester tester, FakeRealtimeHub hub) async {
      final party = buildPartyRepository()
        ..levelGrantList = [
          LevelGrant(
            id: 'g1',
            characterId: 'ch1',
            characterName: 'Thorin',
            level: 4,
            grantedAt: DateTime.utc(2026, 12, 5, 11, 3),
          ),
        ];
      await pumpRealApp(
        tester,
        location: '/campaigns/c1/dm',
        realtime: hub,
        fakes: buildCampaignFakes(role: CampaignRole.dm, party: party),
      );
      await tester.ensureVisible(find.byKey(const Key('dm-sent')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dm-sent-level:g1')), findsOneWidget);
      return party;
    }

    testWidgets('a level another DM revokes leaves Sent to the table', (tester) async {
      final hub = FakeRealtimeHub();
      final party = await pumpTable(tester, hub);

      party.levelGrantList = [];
      hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch1'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dm-sent-level:g1')), findsNothing);
    });

    testWidgets('an update of a character without an open grant does not reload them', (
      tester,
    ) async {
      final hub = FakeRealtimeHub();
      final party = await pumpTable(tester, hub);

      party.levelGrantList = [];
      hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch2'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dm-sent-level:g1')), findsOneWidget);
    });
  });
}
