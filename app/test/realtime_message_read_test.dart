import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';
import 'helpers/party_fakes_messages.dart';

class _CountingMessages extends FakeMessagesRepository {
  _CountingMessages() : super(messages: [makeMessage()]);

  int unreadReads = 0;

  @override
  Future<int> unreadCount(String campaignId) {
    unreadReads++;
    return super.unreadCount(campaignId);
  }
}

void main() {
  testWidgets('a message read on another device clears the unread badge here', (tester) async {
    final hub = FakeRealtimeHub();
    final messages = _CountingMessages();
    await pumpRealApp(
      tester,
      location: '/campaigns/c1/player',
      realtime: hub,
      fakes: AppFakes(
        campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
        characters: FakeCharactersRepository(
          characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
        ),
        messages: messages,
      ),
    );
    final before = messages.unreadReads;
    expect(before, greaterThan(0));

    hub.emit(const MessageRead(campaignId: 'c1', characterId: 'ch1', entityId: 'm1'));
    await tester.pumpAndSettle();

    expect(messages.unreadReads, greaterThan(before));
  });
}
