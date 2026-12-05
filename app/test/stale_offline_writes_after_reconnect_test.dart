import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/features/campaigns/ui/campaign_shell.dart';

import 'realtime_fixtures.dart';

void main() {
  group('stale-screens audit', () {
    testWidgets('once the hub is back, writes are enabled again without any read', (tester) async {
      final (:hub, characters: _, stash: _, router: _) = await pumpRealtimeShell(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(CampaignShell)));

      container.read(connectivityProvider.notifier).reportRequestFailed();
      hub.setStatus(RealtimeStatus.reconnecting);
      await tester.pumpAndSettle();
      hub.setStatus(RealtimeStatus.connected);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('connection-banner-offline')), findsNothing);
      expect(container.read(canWriteProvider), isTrue);
    });
  }, skip: 'stale-screens audit: SH-writes-stuck');
}
