import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';
import 'package:opentrpg_core/features/campaigns/ui/campaign_shell.dart';

import 'realtime_fixtures.dart';

void main() {
  group('stale-screens audit', () {
    testWidgets('screens loaded without network are read again when the network returns', (
      tester,
    ) async {
      final (:hub, :characters, stash: _, router: _) = await pumpRealtimeShell(
        tester,
        offline: true,
      );
      final reads = characters.reads.length;
      final lists = characters.listReads;

      final container = ProviderScope.containerOf(tester.element(find.byType(CampaignShell)));
      container.read(connectivityProvider.notifier).reportRequestSucceeded();
      await tester.pumpAndSettle();

      expect(hub.connects, ['c1']);
      expect(characters.reads.length + characters.listReads, greaterThan(reads + lists));
    });
  }, skip: 'stale-screens audit: SH-offline-start');
}
