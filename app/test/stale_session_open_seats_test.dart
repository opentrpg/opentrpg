import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_dnd5e/characters/models.dart' show OpenSeat, OpenSeatVehicle;
import 'package:opentrpg_dnd5e/characters/repository/entity_api.dart';

import 'entity_fixtures.dart';
import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

const _vehicle = OpenSeatVehicle(
  entityId: 'e9',
  name: 'Example walker',
  ownerCharacterId: 'ch2',
  ownerCharacterName: 'Ilsa',
  seats: [OpenSeat(key: 'helm')],
);

void main() {
  group('My session free seats', () {
    testWidgets('a vehicle another player opens shows its free seats', (tester) async {
      final entities = FakeEntityRepository();
      final hub = FakeRealtimeHub();
      await pumpRealApp(
        tester,
        location: '/campaigns/c1/player',
        realtime: hub,
        fakes: AppFakes(
          campaigns: FakeCampaignsRepository(
            campaigns: [makeCampaign(myRole: CampaignRole.player)],
          ),
          characters: FakeCharactersRepository(
            characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
          ),
        ),
        overrides: [entityRepositoryProvider.overrideWithValue(entities)],
      );
      await openCombatSection(tester, 'more');
      expect(find.byKey(const Key('entity-open-seats')), findsNothing);

      entities.seats = const [_vehicle];
      hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch2'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('entity-open-seats')), findsOneWidget);
    });
  }, skip: 'stale-screens audit: D5E-05');
}
