import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/home_fakes.dart';

void main() {
  testWidgets('Home reloads its lists when the app comes back from the background', (tester) async {
    final campaigns = CountingHomeCampaigns();
    final sessions = CountingHomeSessions();
    final resumes = StreamController<void>.broadcast();
    addTearDown(resumes.close);
    await pumpRealApp(
      tester,
      location: '/',
      fakes: AppFakes(campaigns: campaigns, sessions: sessions),
      overrides: [appResumedAfterBackgroundProvider.overrideWithValue(resumes.stream)],
    );
    final lists = campaigns.lists;
    final invitations = campaigns.invitationReads;
    final nextSessions = sessions.reads;

    resumes.add(null);
    await tester.pumpAndSettle();

    expect(campaigns.lists, greaterThan(lists));
    expect(campaigns.invitationReads, greaterThan(invitations));
    expect(sessions.reads, greaterThan(nextSessions));
  });

  testWidgets('Home reloads its lists when the user leaves a campaign', (tester) async {
    final campaigns = CountingHomeCampaigns();
    final router = await pumpRealApp(
      tester,
      location: '/',
      fakes: AppFakes(
        campaigns: campaigns,
        characters: FakeCharactersRepository(
          characters: [makeCharacterJson(status: 'Active', combat: makeCombatJson())],
        ),
      ),
    );
    router.go('/campaigns/c1/player');
    await tester.pumpAndSettle();
    final before = campaigns.reads;

    router.go('/');
    await tester.pumpAndSettle();

    expect(campaigns.reads, greaterThan(before));
  });
}
