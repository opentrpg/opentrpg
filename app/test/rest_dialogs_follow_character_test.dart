import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Page;
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';

import 'class_panel_renderer_fixtures.dart' show wizardJson;
import 'combat_fixtures.dart';
import 'combat_server_panels_fixtures.dart';
import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';
import 'recovery_reminder_fixtures.dart';

void _spendHitDice(FakeCharactersRepository repo, int remaining) {
  final sheet = repo.characterJson('ch1')['sheet'] as Map<String, dynamic>;
  sheet['hitDice'] = [
    {'classIndex': 'fighter', 'die': 10, 'total': 3, 'remaining': remaining},
  ];
}

void _refresh(WidgetTester tester, Finder inside) =>
    ProviderScope.containerOf(tester.element(inside))
        .invalidate(characterControllerProvider('ch1'));

void main() {
  group('rest dialogs follow the character while open', () {
    testWidgets('the short rest dialog shows the hit dice left now', (tester) async {
      final repo = repoCombat();
      await pumpCombat(tester, characters: repo, role: CampaignRole.dm);
      await openCombatSection(tester, 'more');
      await tapCombat(tester, 'rest-short');
      await tapCombat(tester, 'hit-dice-fighter-plus');
      await tapCombat(tester, 'hit-dice-fighter-plus');

      _spendHitDice(repo, 1);
      _refresh(tester, find.byKey(const Key('rest-short-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Fighter (d10)\n1 of 3 left'), findsOneWidget);
      await tapCombat(tester, 'rest-short-confirm');
      expect(repo.shortRests, [
        {'fighter': 1},
      ]);
    });

    testWidgets('the rest request sheet shows the hit dice left now', (tester) async {
      final repo = repoCombat();
      await pumpCombat(tester, characters: repo);
      await openCombatSection(tester, 'more');
      await tapCombat(tester, 'rest-request-short');
      await tapCombat(tester, 'hit-dice-fighter-plus');
      await tapCombat(tester, 'hit-dice-fighter-plus');

      _spendHitDice(repo, 1);
      _refresh(tester, find.byKey(const Key('rest-request-sheet')));
      await tester.pumpAndSettle();

      expect(find.text('Fighter (d10)\n1 of 3 left'), findsOneWidget);
      await tapCombat(tester, 'rest-request-short-confirm');
      expect(repo.restRequests.single.hitDice, {'fighter': 1});
    });

    testWidgets('the recovery dialog shows the slots spent now', (tester) async {
      final json = makeCharacterJson(
        status: 'Active',
        classes: const [
          {'classIndex': 'wizard', 'className': 'Wizard', 'level': 4},
        ],
        combat: combatWithPanels([wizardJson()])
          ..['spellSlots'] = [
            {'level': 1, 'max': 4, 'used': 3},
            {'level': 2, 'max': 3, 'used': 1},
          ],
      );
      final repo = await pumpRecovery(
        tester,
        json,
        repository: RunPanelsRepository(characters: [json]),
      );
      final combat = repo.characterJson('ch1')['combat'] as Map<String, dynamic>;
      combat['spellSlots'] = [
        {'level': 1, 'max': 4, 'used': 3},
        {'level': 2, 'max': 3, 'used': 0},
      ];

      await tester.tap(find.text('Use'));
      await tester.pumpAndSettle();

      IconButton plus(int level) =>
          tester.widget<IconButton>(find.byKey(Key('arcane-level-$level-plus')));
      expect(plus(1).onPressed, isNotNull);
      expect(plus(2).onPressed, isNull);
    });
  });
}
