import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';

import 'helpers/spanish_locale.dart';
import 'wizard_catalog_fixtures.dart';
import 'wizard_fixtures.dart';

void main() {
  testWidgets('the subclass heading of a first-level subclass is named in Spanish', (tester) async {
    useSpanish(tester);
    final catalog = wizardCatalog();
    catalog.classDetails['cleric'] = const ClassDetail(
      index: 'cleric',
      name: 'Cleric',
      hitDie: 8,
      subclassLevel: 1,
      subclassFlavor: 'Divine Domain',
      savingThrows: ['wis', 'cha'],
      skillChoices: SkillChoices(choose: 2, from: ['history', 'insight', 'medicine']),
      subclasses: [Subclass(index: 'life', name: 'Life Domain')],
      levels: [ClassLevel(level: 1)],
    );
    await pumpWizard(tester, catalog: catalog);
    await wizardName(tester);
    await wizardNext(tester);
    await wizardTap(tester, find.byKey(const Key('race-human')));
    await wizardNext(tester);
    await wizardTap(tester, find.byKey(const Key('class-cleric')));
    expect(wizardText(tester, 'wizard-subclass-title'), 'Dominio divino');
    expect(
      find.descendant(
        of: find.byKey(const Key('subclass-life')),
        matching: find.text('Dominio de la Vida'),
      ),
      findsOneWidget,
    );
  });
}
