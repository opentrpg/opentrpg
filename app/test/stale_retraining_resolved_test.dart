import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

Map<String, dynamic> _plan(String ability) => {
  'characterId': 'ch1',
  'choices': [
    {
      'choiceId': 'choice-4',
      'classIndex': 'fighter',
      'level': 4,
      'asi': {ability: 2},
      'abilityScores': {'str': 14, 'dex': 12, 'con': 14, 'int': 10, 'wis': 10, 'cha': 10},
      'abilityMax': {'str': 20, 'dex': 20, 'con': 20, 'int': 20, 'wis': 20, 'cha': 20},
      'feats': <Object>[],
    },
  ],
};

void main() {
  testWidgets('a resolved retraining request reaches the open retraining page', (tester) async {
    final characters = FakeCharactersRepository(
      characters: [
        makeCharacterJson(
          status: 'Active',
          classes: [
            {'classIndex': 'fighter', 'className': 'Fighter', 'level': 4},
          ],
        ),
      ],
    );
    characters.retrainPlans['ch1'] = _plan('str');
    final hub = FakeRealtimeHub();
    final router = await pumpRealApp(
      tester,
      location: '/campaigns/c1/player',
      realtime: hub,
      fakes: AppFakes(
        campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
        characters: characters,
      ),
    );
    router.push('/characters/ch1/retraining');
    await tester.pumpAndSettle();
    expect(find.text('+2 Strength'), findsOneWidget);

    characters.retrainPlans['ch1'] = _plan('dex');
    hub.emit(const ChangeRequestResolved(campaignId: 'c1', characterId: 'ch1'));
    await tester.pumpAndSettle();

    expect(find.text('+2 Dexterity'), findsOneWidget);
    expect(find.text('+2 Strength'), findsNothing);
  });
}
