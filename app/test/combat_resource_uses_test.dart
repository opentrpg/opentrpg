import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/core/storage/local_preferences.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'class_panel_renderer_fixtures.dart' show bardJson;
import 'combat_fixtures.dart';
import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';
import 'helpers/app_pump_fakes.dart';
import 'helpers/app_pump_real.dart';
import 'helpers/fake_realtime_hub.dart';
import 'helpers/fakes.dart';

Map<String, dynamic> _resource(
  String id,
  String name, {
  String? key,
  int used = 0,
  String? timing,
}) => {
  'id': id,
  'key': ?key,
  'name': name,
  'max': 2,
  'used': used,
  'recharge': 'ShortRest',
  'timing': ?timing,
  'sourceKind': 'trait',
};

FakeCharactersRepository _bard({List<Map<String, dynamic>> counters = const []}) =>
    FakeCharactersRepository(
      characters: [
        makeCharacterJson(
          status: 'Active',
          ownerUserId: 'u1',
          classes: [
            {'classIndex': 'bard', 'className': 'Bard', 'level': 9},
          ],
          combat: {
            ...makeCombatJson(
              resources: [
                {
                  ..._resource('r1', 'Bardic Inspiration', key: 'bardic-inspiration', used: 1),
                  'isAuto': true,
                  'playerRestore': true,
                },
                _resource('r2', 'Breath Weapon', key: 'breath-weapon'),
                _resource('r3', 'Parry Example', key: 'parry-example', timing: 'Reaction'),
              ],
            ),
            'counters': counters,
            'panels': [bardJson()],
          },
        ),
      ],
    );

Finder _inActions(String key) => find.descendant(
  of: find.byKey(const Key('combat-resource-uses')),
  matching: find.byKey(Key(key)),
);

void main() {
  testWidgets('the combat view has no Resources tab', (tester) async {
    await pumpCombat(tester, characters: _bard());
    expect(find.byKey(const Key('combat-tab-actions')), findsOneWidget);
    expect(find.byKey(const Key('combat-tab-status')), findsOneWidget);
    expect(find.byKey(const Key('combat-tab-resources')), findsNothing);
  });

  testWidgets('a resource no panel owns is one Actions row with its chip and spends', (
    tester,
  ) async {
    final repo = _bard();
    await pumpCombat(tester, characters: repo);
    await openCombatSection(tester, 'actions');

    expect(_inActions('resource-r2'), findsOneWidget);
    expect(find.text('Breath Weapon'), findsOneWidget);
    expect(
      find.descendant(of: _inActions('resource-r3'), matching: find.text('Reaction')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('resource-r2-pips')));
    await tester.pumpAndSettle();
    expect(repo.resourceSpends, [(id: 'r2', amount: 1)]);
  });

  testWidgets('a resource a panel block shows appears only in the panel', (tester) async {
    final repo = _bard();
    await pumpCombat(tester, characters: repo);
    await openCombatSection(tester, 'actions');

    expect(find.byKey(const Key('resource-r1')), findsNothing);
    expect(find.byKey(const Key('bardic-inspiration-row')), findsOneWidget);
    for (final tab in ['resources', 'spells', 'status', 'more']) {
      if (find.byKey(Key('combat-tab-$tab')).evaluate().isEmpty) continue;
      await openCombatSection(tester, tab);
      expect(find.text('Bardic Inspiration'), findsNothing);
    }
  });

  testWidgets('the uses of a panel resource open its detail with the restore', (tester) async {
    final repo = _bard();
    await pumpCombat(tester, characters: repo);
    await openCombatSection(tester, 'actions');

    await tester.tap(find.byKey(const Key('bardic-inspiration-resource')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resource-r1')), findsOneWidget);
    expect(find.text('Spent from the class panel'), findsOneWidget);
    await tester.longPress(find.byKey(const Key('resource-r1-pips')));
    await tester.pumpAndSettle();
    expect(repo.resourceRestores, [(id: 'r1', amount: 1)]);
    expect(repo.resourceSpends, isEmpty);
  });

  testWidgets('counters are in Status', (tester) async {
    final repo = _bard(
      counters: [
        {'key': 'example-tally', 'name': 'Tally', 'value': 2, 'max': 10},
      ],
    );
    await pumpCombat(tester, characters: repo);
    await openCombatSection(tester, 'status');
    expect(
      find.descendant(
        of: find.byKey(const Key('combat-counters')),
        matching: find.byKey(const Key('counter-example-tally')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a character.updated after the initiative shows the recovered uses', (tester) async {
    SharedPreferences.setMockInitialValues({'character.ch1.mainView': 'combat'});
    final prefs = await SharedPreferences.getInstance();
    final repo = _bard();
    repo.changeCombat('ch1', (c) => (c['resources'] as List)[1]['used'] = 2);
    final hub = FakeRealtimeHub();
    await pumpRealApp(
      tester,
      location: '/campaigns/c1/player',
      size: const Size(800, 4000),
      fakes: AppFakes(
        campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
        characters: repo,
      ),
      realtime: hub,
      overrides: [localPreferencesProvider.overrideWithValue(prefs)],
    );
    expect(find.byKey(const Key('resources-initiative')), findsNothing);
    expect(find.byKey(const Key('resource-r2-count')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('resource-r2-count'))).data, '0 / 2');

    repo.changeCombat('ch1', (c) => (c['resources'] as List)[1]['used'] = 0);
    hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch1'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('resource-r2-count'))).data, '2 / 2');
  });
}
