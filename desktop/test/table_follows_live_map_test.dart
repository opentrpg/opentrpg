import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:opentrpg_core/core/projector/table_projector.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/campaigns/ui/campaign_shell.dart';
import 'package:opentrpg_core/features/lore/data/lore_repository.dart';
import 'package:opentrpg_core/features/maps/data/maps_repository.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/content_fakes.dart';
import '../../app/test/helpers/fake_realtime_hub.dart';
import '../../app/test/helpers/fakes.dart';
import 'map_table_helpers.dart';

void main() {
  testWidgets('the table follows a change of its map while the DM looks at another one', (
    tester,
  ) async {
    final hub = FakeRealtimeHub();
    final output = FakeProjectorOutput();
    final maps = FakeMapsRepository(
      isDm: true,
      maps: [
        makeMap(pins: [makePin()]),
        makeMap(id: 'm2', name: 'Puerto Sombrío'),
      ],
    );
    await pumpRealApp(
      tester,
      location: '/campaigns/c1/dm',
      size: desktopSize,
      desktop: true,
      realtime: hub,
      fakes: AppFakes(
        campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.dm)]),
      ),
      overrides: [
        fakeImageLoaderOverride(),
        mapsRepositoryProvider.overrideWithValue(maps),
        loreRepositoryProvider.overrideWithValue(FakeLoreRepository(isDm: true)),
        projectorOutputProvider.overrideWithValue(output),
      ],
    );
    unawaited(
      GoRouter.of(tester.element(find.byType(CampaignShell))).push('/campaigns/c1/maps/m1'),
    );
    await tester.pumpAndSettle();
    await pressKey(tester, LogicalKeyboardKey.keyL);
    expect(output.scenes.single.pins.map((p) => p.title), ['Fortaleza']);
    await tester.tap(find.byKey(const Key('workbench-map-m2')));
    await tester.pumpAndSettle();

    maps.maps[0] = makeMap(
      pins: [
        makePin(),
        makePin(id: 'p2', x: 0.7, title: 'Atalaya'),
      ],
    );
    hub.emitJson({'type': 'map.updated', 'campaignId': 'c1', 'entityId': 'm1'});
    await tester.pumpAndSettle();

    expect(output.refreshes.last.pins.map((p) => p.title), ['Fortaleza', 'Atalaya']);
    expect(output.refreshes.last.mapId, 'm1');
  });
}
