import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/core/realtime/signalr_realtime_hub.dart';

import 'helpers/network_change_helpers.dart';

Map<String, Object?> _event(String campaignId, int seq, int prev) => {
  'type': 'party.stash.updated',
  'campaignId': campaignId,
  'seq': seq,
  'prev': prev,
};

void main() {
  group('hub with several campaigns', () {
    late FakeHubLinks links;
    late SignalRRealtimeHub hub;
    late List<CampaignEvent> received;

    setUp(() {
      links = FakeHubLinks();
      hub = SignalRRealtimeHub(
        endpoint: () => (baseUrl: 'https://trpg.example.com', pinnedFingerprint: null),
        accessToken: () async => 'token',
        linkFactory: links.call,
      );
      received = [];
      hub.events.listen(received.add);
    });

    tearDown(() => hub.dispose());

    test('joins every campaign on one connection and keeps a chain per campaign', () async {
      await hub.connect('c1');
      await hub.connect('c2');
      final link = links.created.single;

      link.emit(_event('c1', 11, 10));
      link.emit(_event('c2', 21, 20));
      link.emit(_event('c1', 11, 10));
      link.drop();
      link.reconnected();
      await pumpEventQueue();

      expect(hub.campaignIds, {'c1', 'c2'});
      expect(hub.status, RealtimeStatus.connected);
      expect(received.map((e) => e.campaignId), ['c1', 'c2']);
      expect(link.invocations, [
        'JoinCampaign c1,null',
        'JoinCampaign c2,null',
        'JoinCampaign c1,11',
        'JoinCampaign c2,21',
      ]);
    });

    test('leaving one campaign keeps the others; leaving the last one closes it', () async {
      await hub.connect('c1');
      await hub.connect('c2');
      final link = links.created.single;

      await hub.leave('c2');
      expect(link.invocations.last, 'LeaveCampaign c2');
      expect(hub.status, RealtimeStatus.connected);
      expect(link.stops, 0);

      await hub.leave('c1');
      expect(hub.campaignIds, isEmpty);
      expect(hub.status, RealtimeStatus.disconnected);
      expect(link.stops, greaterThan(0));
    });

    test('the user scope keeps one connection with no campaign joined', () async {
      await hub.connectUser();
      final link = links.created.single;
      expect(hub.status, RealtimeStatus.connected);
      expect(link.invocations, isEmpty);

      await hub.connect('c1');
      await hub.leave('c1');
      expect(links.created, hasLength(1));
      expect(link.invocations, ['JoinCampaign c1,null', 'LeaveCampaign c1']);
      expect((hub.status, link.stops), (RealtimeStatus.connected, 0));

      link.drop();
      link.reconnected();
      await pumpEventQueue();
      expect(hub.status, RealtimeStatus.connected);

      await hub.leaveUser();
      expect(hub.status, RealtimeStatus.disconnected);
      expect(link.stops, greaterThan(0));
    });
  });
}
