import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/cache/stale_data.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/features/campaigns/ui/campaign_shell.dart';

import 'realtime_fixtures.dart';

void main() {
  group('stale screens', () {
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

    for (final (campaign, refreshes) in [('c1', true), ('c2', false)]) {
      testWidgets('a reconnection reloads screens of $campaign served from the cache: $refreshes', (
        tester,
      ) async {
        final (:hub, :characters, stash: _, router: _) = await pumpRealtimeShell(tester);
        final container = ProviderScope.containerOf(tester.element(find.byType(CampaignShell)));
        final before = characters.reads.length + characters.listReads;

        container
            .read(staleDataProvider.notifier)
            .report('/campaigns/$campaign/characters?page=1', DateTime.utc(2026));
        hub.setStatus(RealtimeStatus.reconnecting);
        await tester.pumpAndSettle();
        hub.setStatus(RealtimeStatus.connected);
        await tester.pumpAndSettle();

        final after = characters.reads.length + characters.listReads;
        expect(after > before, refreshes);
      });
    }
  });
}
