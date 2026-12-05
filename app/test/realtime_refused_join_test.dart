import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_state.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/core/realtime/realtime_provider.dart';
import 'package:opentrpg_core/core/realtime/signalr_realtime_hub.dart';

import 'helpers/fakes.dart';
import 'helpers/network_change_helpers.dart';

void main() {
  testWidgets('a campaign the server refuses to join leaves the other one live', (tester) async {
    final links = FakeHubLinks()..refusedJoins = {'c2'};
    final hub = SignalRRealtimeHub(
      endpoint: () => (baseUrl: 'https://trpg.example.com', pinnedFingerprint: null),
      accessToken: () async => 'token',
      linkFactory: links.call,
    );
    final source = NetworkSource();
    final container = ProviderContainer(
      overrides: [
        connectivitySourceProvider.overrideWithValue(source),
        authControllerProvider.overrideWith(() => FixedAuthController(AuthSignedIn(makeUser()))),
        realtimeHubProvider.overrideWithValue(hub),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await source.controller.close();
    });
    final received = <CampaignEvent>[];
    hub.events.listen(received.add);
    container
      ..listen(campaignRealtimeProvider('c1'), (_, _) {})
      ..listen(campaignRealtimeProvider('c2'), (_, _) {});
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(minutes: 5));

    final link = links.created.single;
    expect(container.read(campaignRealtimeProvider('c1')).status, RealtimeStatus.connected);
    expect(container.read(campaignRealtimeProvider('c2')).status, RealtimeStatus.disconnected);
    expect(hub.campaignIds, {'c1'});
    expect(link.invocations.where((i) => i.startsWith('JoinCampaign c2')), hasLength(1));
    expect(link.stops, 0);

    link.emit({'type': 'party.stash.updated', 'campaignId': 'c1', 'seq': 5, 'prev': null});
    await tester.pump();
    expect(received.single.campaignId, 'c1');
  });
}
