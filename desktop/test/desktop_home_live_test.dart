import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/fake_realtime_hub.dart';
import '../../app/test/helpers/fakes.dart';

void main() {
  testWidgets('desktop Home follows a rename with no campaign open', (tester) async {
    final hub = FakeRealtimeHub();
    final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign()]);
    await pumpRealApp(
      tester,
      location: '/',
      size: const Size(1400, 900),
      desktop: true,
      realtime: hub,
      fakes: AppFakes(campaigns: campaigns),
    );

    expect(hub.followsUser, isTrue);
    expect(hub.connects, isEmpty);

    campaigns.campaigns[0] = makeCampaign(name: 'Costa de Ámbar');
    hub.emitJson({'type': 'campaign.updated', 'campaignId': 'c1'});
    await tester.pumpAndSettle();

    expect(find.text('Costa de Ámbar'), findsWidgets);
    expect(find.text('La Mina Perdida'), findsNothing);
  });

  testWidgets('desktop Home shows the live seal of the user connection', (tester) async {
    await pumpRealApp(
      tester,
      location: '/',
      size: const Size(1400, 900),
      desktop: true,
      realtime: FakeRealtimeHub(),
    );

    final home = find.byKey(const Key('home-page'));
    expect(
      find.descendant(of: home, matching: find.byKey(const Key('realtime-connected'))),
      findsOneWidget,
    );
  });
}
