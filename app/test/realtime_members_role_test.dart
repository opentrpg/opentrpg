import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';
import 'realtime_fixtures.dart';

Future<(FakeCampaignsRepository, FakeRealtimeHub, CountingCharacters, GoRouter)> _pump(
  WidgetTester tester,
  CampaignRole role,
  String location,
) async {
  final campaigns = FakeCampaignsRepository(campaigns: [makeCampaign(myRole: role)]);
  final hub = FakeRealtimeHub();
  final characters = CountingCharacters(isDm: role.isAtLeastDm);
  final router = await pumpRealApp(
    tester,
    location: location,
    realtime: hub,
    fakes: AppFakes(campaigns: campaigns, characters: characters),
  );
  expect(locationOf(router), location);
  return (campaigns, hub, characters, router);
}

void _changeRole(FakeCampaignsRepository campaigns, CampaignRole role) =>
    campaigns.campaigns[0] = campaigns.campaigns[0].copyWith(myRole: role);

void main() {
  testWidgets('a demoted DM leaves the DM table for My session and reloads what they see', (
    tester,
  ) async {
    final (campaigns, hub, characters, router) = await _pump(
      tester,
      CampaignRole.dm,
      '/campaigns/c1/dm',
    );
    final listReads = characters.listReads;

    _changeRole(campaigns, CampaignRole.player);
    hub.emit(const MembersUpdated(campaignId: 'c1'));
    await tester.pumpAndSettle();

    expect(locationOf(router), '/campaigns/c1/player');
    expect(characters.listReads, greaterThan(listReads));
  });

  testWidgets('a demoted DM leaves a DM-only page but a role kept stays where it is', (
    tester,
  ) async {
    final (campaigns, hub, _, router) = await _pump(tester, CampaignRole.dm, '/campaigns/c1/dm');
    unawaited(router.push('/campaigns/c1/lore/new'));
    await tester.pumpAndSettle();

    hub.emit(const MembersUpdated(campaignId: 'c1'));
    await tester.pumpAndSettle();
    expect(locationOf(router), '/campaigns/c1/lore/new');

    _changeRole(campaigns, CampaignRole.player);
    hub.emit(const MembersUpdated(campaignId: 'c1'));
    await tester.pumpAndSettle();
    expect(locationOf(router), '/campaigns/c1/player');
  });

  testWidgets('a player promoted to DM gets the DM table', (tester) async {
    final (campaigns, hub, _, router) = await _pump(
      tester,
      CampaignRole.player,
      '/campaigns/c1/player',
    );

    _changeRole(campaigns, CampaignRole.dm);
    hub.emit(const MembersUpdated(campaignId: 'c1'));
    await tester.pumpAndSettle();

    expect(locationOf(router), '/campaigns/c1/dm');
  });
}
