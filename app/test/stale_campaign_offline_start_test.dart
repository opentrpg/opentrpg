import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';
import 'realtime_fixtures.dart';

class _LaterOnline extends ConnectivityController {
  static _LaterOnline? last;

  @override
  ConnectivityStatus build() {
    last = this;
    return const ConnectivityStatus(hasNetwork: false);
  }

  void goOnline() => state = const ConnectivityStatus(networkGeneration: 1);
}

void main() {
  group('stale screens', () {
    testWidgets('a campaign opened offline reloads its screens when the network returns', (
      tester,
    ) async {
      final hub = FakeRealtimeHub();
      final characters = CountingCharacters(
        characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
      );
      await pumpRealApp(
        tester,
        location: '/campaigns/c1/player',
        realtime: hub,
        fakes: AppFakes(
          campaigns: FakeCampaignsRepository(campaigns: [makeCampaign()]),
          characters: characters,
        ),
        overrides: [connectivityProvider.overrideWith(_LaterOnline.new)],
      );
      expect(hub.connects, isEmpty);
      int loads() => characters.listReads + characters.reads.length;
      final before = loads();
      expect(before, greaterThan(0));

      _LaterOnline.last!.goOnline();
      await tester.pumpAndSettle();

      expect(hub.connects, ['c1']);
      expect(loads(), greaterThan(before));
    });
  }, skip: 'stale-screens audit: CORE-S3-04');
}
