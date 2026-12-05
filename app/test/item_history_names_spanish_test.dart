import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/items/data/models.dart';

import 'characters_fixtures.dart';
import 'helpers/character_fakes.dart';
import 'helpers/item_fakes.dart';
import 'helpers/spanish_locale.dart';
import 'items_fixtures.dart';

const _lantern = {
  'name': 'Farol del libro',
  'originalName': 'Ledger Lantern',
  'index': 'example-ledger-lantern',
};

void main() {
  testWidgets('transactions name SRD items through the glossary and keep server translations', (
    tester,
  ) async {
    useSpanish(tester);
    final inventory = FakeInventoryRepository();
    final shops = FakeShopsRepository(inventory: inventory)
      ..history.addAll([
        Transaction.fromJson(const {
          'id': 'tx1',
          'type': 'Purchase',
          'itemName': 'Farol del libro',
          'itemOriginalName': 'Ledger Lantern',
          'itemIndex': 'example-ledger-lantern',
          'shopName': 'Tienda',
          'total': 200,
        }),
        Transaction.fromJson(const {
          'id': 'tx2',
          'type': 'StashTake',
          'itemName': 'Longsword',
          'itemIndex': 'longsword',
          'characterName': 'Thorin',
        }),
        Transaction.fromJson(const {
          'id': 'tx3',
          'type': 'StashMoneyAdd',
          'itemName': 'Oro añadido al alijo',
          'total': 1000,
        }),
      ]);
    await pumpAppItems(
      tester,
      location: '/campaigns/c1/transactions',
      inventory: inventory,
      shops: shops,
    );

    expect(find.text('Farol del libro ×1'), findsOneWidget);
    expect(find.text('Espada larga ×1'), findsOneWidget);
    expect(find.text('Oro añadido al alijo'), findsOneWidget);
    expect(find.textContaining('Longsword'), findsNothing);
  });

  testWidgets('item change requests name the item in the device language', (tester) async {
    useSpanish(tester);
    final repository = FakeCharactersRepository(
      isDm: true,
      characters: [makeCharacterJson(status: 'Active')],
      requests: [
        makeChangeRequest(
          type: 'RemoveItem',
          payload: const {'itemId': 'i1', 'quantity': 1, 'itemName': 'Longsword'},
          before: const {'quantity': 1},
          item: const {'name': 'Longsword', 'index': 'longsword'},
        ),
        makeChangeRequest(
          id: 'cr2',
          type: 'AddItem',
          payload: const {'templateId': 't-lantern', 'quantity': 1},
          before: const {
            'template': {'name': 'Ledger Lantern', 'index': 'example-ledger-lantern'},
          },
          item: _lantern,
        ),
      ],
    );
    await pumpCharactersApp(
      tester,
      characters: repository,
      location: '/campaigns/c1/change-requests',
      role: CampaignRole.dm,
    );
    await tester.tap(find.byKey(const Key('change-request-tile-cr1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('change-request-tile-cr2')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Espada larga'), findsWidgets);
    expect(find.textContaining('Farol del libro'), findsWidgets);
    expect(find.textContaining('Longsword'), findsNothing);
    expect(find.textContaining('Ledger Lantern'), findsNothing);
  });
}
