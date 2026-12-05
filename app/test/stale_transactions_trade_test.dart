import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/catalog/catalog_models.dart' show Page;
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/items/data/models.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';
import 'helpers/item_fakes.dart';

class _CountingShops extends FakeShopsRepository {
  _CountingShops({required super.inventory}) : super(isDm: true);

  int transactionReads = 0;

  @override
  Future<Page<Transaction>> transactions(
    String campaignId, {
    String? characterId,
    int page = 1,
    int pageSize = 30,
  }) {
    transactionReads++;
    return super.transactions(campaignId, characterId: characterId, page: page, pageSize: pageSize);
  }
}

Future<(FakeRealtimeHub, _CountingShops, int)> _pumpLedger(WidgetTester tester) async {
  final hub = FakeRealtimeHub();
  final inventory = FakeInventoryRepository();
  final shops = _CountingShops(inventory: inventory);
  final router = await pumpRealApp(
    tester,
    location: '/campaigns/c1/dm',
    realtime: hub,
    fakes: AppFakes(
      campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.dm)]),
      characters: FakeCharactersRepository(
        characters: [makeCharacterJson(status: 'Active')],
        isDm: true,
      ),
      inventory: inventory,
      shops: shops,
    ),
  );
  unawaited(router.push('/campaigns/c1/transactions'));
  await tester.pumpAndSettle();
  expect(shops.transactionReads, greaterThan(0));
  return (hub, shops, shops.transactionReads);
}

void main() {
  group('stale screens', () {
    testWidgets('a trade by a player reloads the open ledger of the DM', (tester) async {
      final (hub, shops, reads) = await _pumpLedger(tester);

      hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch1'));
      hub.emit(const ShopUpdated(campaignId: 'c1', entityId: 's1'));
      await tester.pumpAndSettle();

      expect(shops.transactionReads, reads + 1);
    });

    testWidgets('a stash move reloads the open ledger of the DM', (tester) async {
      final (hub, shops, reads) = await _pumpLedger(tester);

      hub.emit(const PartyStashUpdated(campaignId: 'c1'));
      await tester.pumpAndSettle();

      expect(shops.transactionReads, reads + 1);
    });
  });
}
