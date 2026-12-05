import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';

import 'combat_fixtures.dart';

void main() {
  group('Status tab', () {
    const tiles = {
      'combat-ac': 'AC',
      'combat-initiative': 'Initiative',
      'combat-speed': 'Speed (ft)',
      'combat-perception': 'Passive Perception',
      'combat-proficiency': 'Proficiency',
      'combat-inspiration': 'Inspiration',
    };

    testWidgets('shows the combat numbers as tiles in the Status tab', (tester) async {
      final repo = FakeCharactersRepository(
        characters: [
          makeCharacterJson(
            status: 'Active',
            combat: makeCombatJson(),
            breakdowns: {
              'armorClass': makeBreakdownJson([
                ('base', 'Armadura de cuero', 11),
                ('ability', 'Destreza', 2),
              ]),
            },
          ),
        ],
      );
      await pumpCombat(tester, characters: repo);
      expect(find.byKey(const Key('combat-numbers')), findsNothing);

      await openCombatSection(tester, 'status');
      final grid = find.byKey(const Key('combat-numbers'));
      expect(grid, findsOneWidget);
      for (final MapEntry(key: key, value: label) in tiles.entries) {
        final tile = find.descendant(of: grid, matching: find.byKey(Key(key)));
        expect(tile, findsOneWidget, reason: key);
        expect(
          find.descendant(of: tile, matching: find.text(label)),
          findsOneWidget,
          reason: key,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('combat-initiative')),
          matching: find.byKey(const Key('roll-initiative')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('defenses')), findsNothing);
      await tapCombat(tester, 'stat-armorClass');
      expect(find.byKey(const Key('breakdown-sheet')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-title'))).data, 'AC');
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, '17');

      expect(find.byKey(const Key('quick-skills')), findsNothing);
      expect(find.byKey(const Key('all-skills')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the player spends their inspiration but does not give it', (tester) async {
      final repo = repoCombat(inspirationMax: 3);
      await pumpCombat(tester, characters: repo);
      await openCombatSection(tester, 'status');
      String value(String id) => tester.widget<Text>(find.byKey(Key('$id-value'))).data!;
      expect(value('inspiration'), '1');
      expect(find.byKey(const Key('inspiration-plus')), findsNothing);

      await tapCombat(tester, 'inspiration-spend');
      expect(repo.combatPatches.last.inspirationPoints, 0);
      expect(find.byKey(const Key('inspiration-spent')), findsOneWidget);
    });

    testWidgets('the DM gives inspiration', (tester) async {
      final repo = repoCombat(inspirationMax: 3);
      await pumpCombat(tester, characters: repo, role: CampaignRole.dm);
      await openCombatSection(tester, 'status');

      await tapCombat(tester, 'inspiration-plus');
      expect(repo.combatPatches.last.inspirationPoints, 2);
    });

    testWidgets('the "Pacto (niv. 5)" label fits without overflowing', (tester) async {
      final repo = repoCombat(
        combat: makeCombatJson(spellSlots: const [], pactSlots: {'level': 5, 'max': 2, 'used': 0}),
      );
      await pumpCombat(tester, characters: repo);
      await openCombatSection(tester, 'spells');
      tester.view.physicalSize = const Size(400, 7000);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('combat-pact-slots')),
          matching: find.text('Pact (lvl. 5)'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the tap area of the slots hugs the pips and centers them', (tester) async {
      final repo = repoCombat(
        combat: makeCombatJson(spellSlots: const [], pactSlots: {'level': 5, 'max': 2, 'used': 0}),
      );
      await pumpCombat(tester, characters: repo);
      await openCombatSection(tester, 'spells');
      final pips = find.byKey(const Key('combat-pact-slots-pips'));
      final ink = find.descendant(of: pips, matching: find.byType(InkWell));
      final inkRect = tester.getRect(ink);
      final dots = tester.getRect(find.descendant(of: pips, matching: find.byType(Wrap)));
      expect(dots.width, 38);
      expect(inkRect.width, 54);
      expect(inkRect.height, 48);
      expect(dots.center, inkRect.center);
      expect(tester.getRect(pips), inkRect);
      expect(
        inkRect.width,
        lessThan(tester.getRect(find.byKey(const Key('combat-pact-slots'))).width),
      );
    });
  });
}
