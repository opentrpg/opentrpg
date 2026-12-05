import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:opentrpg_dnd5e/characters/ui/ability_block.dart';
import 'package:opentrpg_dnd5e/characters/ui/combat/combat_defenses.dart';
import 'package:opentrpg_dnd5e/characters/ui/features_sheet_sections.dart';
import 'package:opentrpg_dnd5e/i18n/glossary.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/icons.dart';

import 'sheet_rules_fixtures.dart';
import 'helpers/icon_expect.dart';

Widget _features(CharacterDetail c) =>
    Builder(builder: (context) => ListView(children: featuresBodySections(context, c)));

void main() {
  group('Defenses', () {
    testWidgets('resistances, immunities, conditions and lost saving throws with their source', (
      tester,
    ) async {
      final c = sheetRulesCharacter(
        resistances: [
          {'damageType': 'cold', 'label': 'Escamado'},
        ],
        sheetExtra: {
          'immunities': [
            {'type': 'poison', 'source': 'race', 'label': 'Escamado'},
          ],
          'conditionImmunities': [
            {'type': 'charmed', 'source': 'feature', 'label': 'Mente firme (nivel 3)'},
          ],
          'lostSavingThrows': [
            {'type': 'wis', 'source': 'feat', 'label': 'Renuncia (dote inicial)'},
          ],
          'lostSkills': [
            {'type': 'athletics', 'source': 'race', 'label': 'Pétreo'},
          ],
        },
      );
      expect(c.sheet.lostSkills.single.type, 'athletics');
      expect(c.sheet.immunities.single.type, 'poison');
      expect(c.sheet.lostSavingThrows.single.label, 'Renuncia (dote inicial)');

      await pumpSheetTab(
        tester,
        ListView(
          children: [
            CombatDefensesGroup(sheet: c.sheet),
            AbilityBlock(character: c, abilityKey: 'wis'),
          ],
        ),
      );

      expect(find.byKey(const Key('defenses')), findsOneWidget);
      expect(find.text('DEFENSES'), findsOneWidget);
      expect(find.byKey(const Key('resistance-cold')), findsOneWidget);
      expect(find.byKey(const Key('immunity-poison')), findsOneWidget);
      expect(find.text('Immunity: veneno · Escamado'), findsOneWidget);
      expect(find.byKey(const Key('condition-immunity-charmed')), findsOneWidget);
      expect(find.text('Immune to hechizado · Mente firme (nivel 3)'), findsOneWidget);
      expectIconBefore(
        tester,
        find.byKey(const Key('damage-type-icon-cold')),
        find.descendant(
          of: find.byKey(const Key('resistance-cold')),
          matching: find.textContaining('Escamado'),
        ),
        expected: AppIcons.damageCold,
      );
      expectIconBefore(
        tester,
        find.byKey(const Key('condition-icon-charmed')),
        find.text('Immune to hechizado · Mente firme (nivel 3)'),
        expected: AppIcons.conditionCharmed,
      );
      expectIconBefore(
        tester,
        find.descendant(
          of: find.byKey(const Key('ability-label-wis')),
          matching: find.byType(AppIcon),
        ),
        find.descendant(
          of: find.byKey(const Key('ability-label-wis')),
          matching: find.byType(Text),
        ),
        expected: AppIcons.abilityWisdom,
      );
      expect(find.byKey(const Key('lost-save-wis')), findsOneWidget);
      expect(find.textContaining('Renuncia (dote inicial)'), findsOneWidget);
      expect(find.byKey(const Key('lost-skill-athletics')), findsOneWidget);
      expect(find.textContaining('Pétreo'), findsOneWidget);
    });

    testWidgets('the size source names the race in the device language', (tester) async {
      debugGlossaryLanguageOverride = 'es';
      addTearDown(() => debugGlossaryLanguageOverride = null);
      final c = sheetRulesCharacter(sheetExtra: {'size': 'Medium', 'sizeSource': 'Human'});
      await pumpSheetTab(tester, _features(c));
      expect(find.textContaining(RegExp(r' · Humano$')), findsOneWidget);
    });

    testWidgets('without defenses there is no section', (tester) async {
      final c = sheetRulesCharacter();
      await pumpSheetTab(
        tester,
        Column(
          children: [
            CombatDefensesGroup(sheet: c.sheet),
            Expanded(child: _features(c)),
          ],
        ),
      );
      expect(find.byKey(const Key('defenses')), findsNothing);
      expect(find.byKey(const Key('features-size')), findsNothing);
    });
  });
}
