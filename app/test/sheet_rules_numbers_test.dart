import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:opentrpg_dnd5e/characters/ui/character_tabs.dart';
import 'package:opentrpg_dnd5e/characters/ui/combat/combat_numbers.dart';
import 'package:opentrpg_dnd5e/characters/ui/features_sheet_sections.dart';

import 'helpers/character_fakes.dart';
import 'sheet_rules_fixtures.dart';

Widget _features(CharacterDetail c) =>
    Builder(builder: (context) => ListView(children: featuresBodySections(context, c)));

void main() {
  group('Combat numbers and features', () {
    testWidgets('class DC, size and extra speeds are explained when tapped', (tester) async {
      final c = sheetRulesCharacter(
        sheetExtra: {
          'classSaveDcs': [
            {
              'classIndex': 'vigia',
              'name': 'CD de vigilancia',
              'ability': 'wis',
              'dc': 12,
              'breakdownKey': 'classSaveDc.vigia.0',
            },
          ],
          'size': 'Small',
          'sizeSource': 'Escamado',
          'speeds': {
            'swim': {'value': 30, 'tags': <String>[]},
            'climb': {'value': 20, 'tags': <String>[]},
          },
        },
        breakdowns: {
          'classSaveDc.vigia.0': makeBreakdownJson([
            ('base', 'Base', 8),
            ('proficiency', 'Competencia', 2),
            ('ability', 'Sabiduría', 1),
            ('feature', 'Ojo atento (nivel 3)', 1),
          ]),
          'speed.swim': makeBreakdownJson([('race', 'Escamado', 30)]),
        },
      );
      await pumpSheetTab(
        tester,
        Column(
          children: [
            CombatNumbersGroup(character: c, canEdit: false, isDm: false),
            Expanded(child: _features(c)),
          ],
        ),
      );

      final dc = find.byKey(const Key('class-save-dc-classSaveDc.vigia.0'));
      expect(find.descendant(of: dc, matching: find.text('12')), findsOneWidget);
      expect(
        find.descendant(of: dc, matching: find.text('CD de vigilancia (Wisdom)')),
        findsOneWidget,
      );
      expect(find.text('Size: Small · Escamado', findRichText: true), findsOneWidget);
      expect(find.byKey(const Key('combat-speed-swim')), findsOneWidget);
      expect(find.byKey(const Key('combat-speed-climb')), findsOneWidget);
      expect(find.text('Swim (ft)'), findsOneWidget);
      expect(find.text('Climb (ft)'), findsOneWidget);

      await tapSheetRules(tester, find.byKey(const Key('stat-classSaveDc.vigia.0')));
      final sheet = find.byKey(const Key('breakdown-sheet'));
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Ojo atento (nivel 3)')),
        findsOneWidget,
      );
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, '12');
    });
  });

  group('Abilities', () {
    testWidgets('the passives are shown and explained', (tester) async {
      final c = sheetRulesCharacter(
        sheetExtra: {'passiveInvestigation': 12, 'passiveInsight': 16},
        breakdowns: {
          'passiveInsight': makeBreakdownJson([
            ('base', 'Base', 10),
            ('ability', 'Sabiduría', 1),
            ('feat', 'Oído fino (dote inicial)', 5),
          ]),
        },
      );
      await pumpSheetTab(tester, AbilitiesTab(character: c));

      expect(find.byKey(const Key('passives')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('passive-passiveInvestigation'))).data, '12');
      expect(tester.widget<Text>(find.byKey(const Key('passive-passiveInsight'))).data, '16');

      await tapSheetRules(tester, find.byKey(const Key('passive-passiveInsight')));
      expect(find.text('Oído fino (dote inicial)'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, '16');
    });
  });
}
