import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_state.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/desktop/data/desktop_workspace.dart';
import 'package:opentrpg_core/features/desktop/ui/desktop_shell.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/character_fakes.dart';
import '../../app/test/helpers/fake_realtime_hub.dart';
import '../../app/test/helpers/fakes.dart';
import '../../app/test/realtime_fixtures.dart';

class _JoinedHub extends FakeRealtimeHub {
  @override
  void emit(CampaignEvent event) {
    if (campaignIds.any(event.isFor)) super.emit(event);
  }
}

void main() {
  group('stale screens', () {
    testWidgets('a tab of one campaign keeps receiving its events after a tab of another opens', (
      tester,
    ) async {
      final hub = _JoinedHub();
      final characters = CountingCharacters(
        characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
      );
      await pumpRealApp(
        tester,
        location: '/campaigns/c1/player',
        size: const Size(1400, 900),
        desktop: true,
        realtime: hub,
        fakes: AppFakes(
          campaigns: FakeCampaignsRepository(
            campaigns: [
              makeCampaign(myRole: CampaignRole.player),
              makeCampaign(id: 'c2', name: 'Example Keep'),
            ],
          ),
          characters: characters,
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(DesktopShell)));
      final user = (container.read(authControllerProvider) as AuthSignedIn).user.id;

      final first = characters.reads.length;
      hub.emit(characterUpdated());
      await tester.pumpAndSettle();
      expect(characters.reads.length, greaterThan(first));

      final workspace = container.read(desktopWorkspaceProvider(user).notifier);
      workspace.open('/campaigns/c2');
      await tester.pumpAndSettle();

      final behind = characters.reads.length;
      hub.emit(characterUpdated());
      await tester.pumpAndSettle();
      workspace.activate(0);
      await tester.pumpAndSettle();
      expect(characters.reads.length, greaterThan(behind));

      workspace.close(container.read(desktopWorkspaceProvider(user)).tabs[1].id);
      await tester.pumpAndSettle();
      expect(hub.campaignIds, {'c1'});

      final second = characters.reads.length;
      hub.emit(characterUpdated());
      await tester.pumpAndSettle();
      expect(characters.reads.length, greaterThan(second));
    });
  });
}
