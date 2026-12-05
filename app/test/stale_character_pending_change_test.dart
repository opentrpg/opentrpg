import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'realtime_fixtures.dart';

void main() {
  group('stale screens', () {
    testWidgets('changeRequest.updated reloads the open sheet of that character', (tester) async {
      final (:hub, :characters, stash: _, :router) = await pumpRealtimeShell(
        tester,
        role: CampaignRole.dm,
        location: '/campaigns/c1/dm',
      );
      unawaited(router.push('/characters/ch1'));
      await tester.pumpAndSettle();
      final reads = characters.reads.where((id) => id == 'ch1').length;
      expect(reads, greaterThan(0));

      hub.emit(const ChangeRequestUpdated(campaignId: 'c1', characterId: 'ch1', entityId: 'cr1'));
      await tester.pumpAndSettle();

      expect(characters.reads.where((id) => id == 'ch1').length, reads + 1);
    });
  }, skip: 'stale-screens audit: CORE-S3-01');
}
