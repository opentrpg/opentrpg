import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:opentrpg_core/core/content/content_visibility.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/lore/data/lore_repository.dart';

import 'helpers/app_pump.dart';
import 'helpers/content_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

Future<(FakeLoreRepository, FakeRealtimeHub, GoRouter)> _pump(
  WidgetTester tester,
  String page,
) async {
  final lore = FakeLoreRepository(entries: [makeLore()], content: {'l1': 'Un valle frío.'});
  final hub = FakeRealtimeHub();
  final router = await pumpRealApp(
    tester,
    location: '/campaigns/c1/player',
    realtime: hub,
    fakes: AppFakes(
      campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
    ),
    overrides: [loreRepositoryProvider.overrideWithValue(lore)],
  );
  unawaited(router.push(page));
  await tester.pumpAndSettle();
  return (lore, hub, router);
}

void main() {
  testWidgets('players see new and edited lore without reopening the list', (tester) async {
    final (lore, hub, _) = await _pump(tester, '/campaigns/c1/general/lore');
    expect(find.text('Valle del Norte'), findsOneWidget);

    lore.entries
      ..[0] = makeLore(title: 'Valle del Sur')
      ..add(makeLore(id: 'l2', title: 'Faro Viejo'));
    hub.emitJson({'type': 'lore.updated', 'campaignId': 'c1', 'entityId': 'l2'});
    await tester.pumpAndSettle();

    expect(find.text('Valle del Sur'), findsOneWidget);
    expect(find.text('Faro Viejo'), findsOneWidget);
  });

  testWidgets('an open entry hidden from players closes back to where it was opened', (
    tester,
  ) async {
    final (lore, hub, router) = await _pump(tester, '/campaigns/c1/lore/l1');
    expect(find.text('Un valle frío.'), findsOneWidget);

    lore.content['l1'] = 'Un valle helado.';
    hub.emitJson({'type': 'lore.updated', 'campaignId': 'c1', 'entityId': 'l1'});
    await tester.pumpAndSettle();
    expect(find.text('Un valle helado.'), findsOneWidget);

    lore.entries[0] = makeLore(visibility: ContentVisibility.dmOnly);
    hub.emitJson({'type': 'lore.updated', 'campaignId': 'c1', 'entityId': 'l1'});
    await tester.pumpAndSettle();

    expect(locationOf(router), '/campaigns/c1/player');
    expect(find.text('This entry is no longer available.'), findsOneWidget);
  });
}
