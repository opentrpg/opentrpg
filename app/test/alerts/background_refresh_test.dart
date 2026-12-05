import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/alerts/session_alerts.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_state.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';
import 'package:opentrpg_core/core/projector/table_projector.dart';
import 'package:opentrpg_core/core/realtime/realtime_provider.dart';
import 'package:opentrpg_core/features/maps/data/maps_controllers.dart';
import 'package:opentrpg_core/features/maps/data/maps_repository.dart';

import '../helpers/content_fakes.dart';
import '../helpers/fake_realtime_hub.dart';
import '../helpers/fakes.dart';
import '../helpers/network_change_helpers.dart';
import '../helpers/projector_fakes.dart';

void main() {
  late bool foreground;
  late FakeMapsRepository maps;
  late FakeRealtimeHub hub;
  late ProviderContainer container;

  Future<void> setUpMaps(WidgetTester tester) async {
    foreground = true;
    maps = FakeMapsRepository(maps: [makeMap()]);
    hub = FakeRealtimeHub();
    container = ProviderContainer(
      overrides: [
        connectivitySourceProvider.overrideWithValue(NetworkSource()),
        authControllerProvider.overrideWith(() => FixedAuthController(AuthSignedIn(makeUser()))),
        realtimeHubProvider.overrideWithValue(hub),
        mapsRepositoryProvider.overrideWithValue(maps),
        appInForegroundProvider.overrideWithValue(() => foreground),
        projectorOutputProvider.overrideWithValue(FakeProjectorOutput()),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(campaignRealtimeProvider('c1'), (_, _) {})
      ..listen(mapDetailControllerProvider('m1'), (_, _) {});
    await container.read(mapDetailControllerProvider('m1').future);
    await tester.pump();
  }

  Future<int> requests(WidgetTester tester) async {
    await tester.pump();
    await container.read(mapDetailControllerProvider('m1').future);
    return maps.requested.length;
  }

  testWidgets('in the foreground a map event refetches the map at once', (tester) async {
    await setUpMaps(tester);

    hub.emitJson({'type': 'map.updated', 'campaignId': 'c1', 'entityId': 'm1'});

    expect(await requests(tester), 2);
  });

  void moveTo(WidgetTester tester, List<AppLifecycleState> states) {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  const hide = [AppLifecycleState.inactive, AppLifecycleState.hidden];
  const show = [AppLifecycleState.inactive, AppLifecycleState.resumed];

  testWidgets('an unfocused window refetches map events at once', (tester) async {
    await setUpMaps(tester);
    foreground = false;
    moveTo(tester, [AppLifecycleState.inactive]);
    addTearDown(() => moveTo(tester, [AppLifecycleState.resumed]));

    hub.emitJson({'type': 'map.fog.updated', 'campaignId': 'c1', 'entityId': 'm1'});

    expect(await requests(tester), 2);
  });

  testWidgets('a hidden app refetches map events at once while the table shows a map', (
    tester,
  ) async {
    await setUpMaps(tester);
    await container.read(tableProjectorProvider.notifier).bringToTable(tableScene());
    foreground = false;
    moveTo(tester, hide);
    addTearDown(() => moveTo(tester, show));

    hub.emitJson({'type': 'map.updated', 'campaignId': 'c1', 'entityId': 'm1'});

    expect(await requests(tester), 2);
  });

  testWidgets('in the background map events wait for the app to show again', (tester) async {
    await setUpMaps(tester);
    foreground = false;
    moveTo(tester, [...hide, AppLifecycleState.paused]);

    hub.emitJson({'type': 'map.updated', 'campaignId': 'c1', 'entityId': 'm1'});
    hub.emitJson({'type': 'map.fog.updated', 'campaignId': 'c1', 'entityId': 'm1'});
    expect(await requests(tester), 1);

    moveTo(tester, [AppLifecycleState.hidden, AppLifecycleState.inactive]);
    expect(await requests(tester), 2);
    moveTo(tester, [AppLifecycleState.resumed]);
  });
}
