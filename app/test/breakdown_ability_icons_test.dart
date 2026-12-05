import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/icons.dart';

import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';

import 'combat_fixtures.dart';

Future<void> _pumpStatus(WidgetTester tester) async {
  final repo = FakeCharactersRepository(
    characters: [
      makeCharacterJson(
        status: 'Active',
        combat: makeCombatJson(),
        spellcasting: [
          {'classIndex': 'wizard', 'ability': 'int', 'saveDc': 13, 'attackBonus': 5},
        ],
        breakdowns: {
          'spellSaveDc.wizard': makeBreakdownJson([
            ('base', 'Base', 8),
            ('proficiency', 'Proficiency', 2),
            ('ability', 'Intelligence (14)', 2),
          ]),
          'armorClass': makeBreakdownJson([('base', 'Base', 10), ('ability', 'Dexterity', 2)]),
        },
      ),
    ],
  );
  await pumpCombat(tester, characters: repo);
  await openCombatSection(tester, 'status');
}

Iterable<AppIcons> _icons(WidgetTester tester, int part) => tester
    .widgetList<AppIcon>(
      find.descendant(of: find.byKey(Key('breakdown-part-$part')), matching: find.byType(AppIcon)),
    )
    .map((w) => w.icon);

void main() {
  testWidgets('an ability line in a breakdown carries that ability\'s icon', (tester) async {
    await _pumpStatus(tester);

    await tapCombat(tester, 'spellcasting-wizard-save');
    expect(_icons(tester, 2), [AppIcons.abilityIntelligence]);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tapCombat(tester, 'stat-armorClass');
    expect(_icons(tester, 1), [AppIcons.abilityDexterity]);
  });
}
