import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';
import 'package:opentrpg_dnd5e/i18n/glossary.dart';

import 'helpers/glossary_helpers.dart';
import 'helpers/spanish_locale.dart';
import 'wizard_catalog_fixtures.dart';
import 'wizard_fixtures.dart';

const _artisanKit = StartingEquipment(
  choices: [
    StartingEquipmentChoice(
      description: "One type of artisan's tools",
      options: [
        StartingEquipmentOption(
          label: "One type of artisan's tools",
          categories: [StartingCategoryPick(category: 'artisans-tools', name: "Artisan's Tools")],
        ),
      ],
    ),
  ],
);

const _artisanTools = EquipmentCategory(
  index: 'artisans-tools',
  name: "Artisan's Tools",
  items: [
    EquipmentCategoryItem(
      templateId: 'alchemists-supplies',
      index: 'alchemists-supplies',
      name: "Alchemist's Supplies",
    ),
    EquipmentCategoryItem(
      templateId: 'brewers-supplies',
      index: 'brewers-supplies',
      name: "Brewer's Supplies",
    ),
  ],
);

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

void main() {
  test('every SRD equipment category has a Spanish name', () {
    expectCovered(GlossaryGroup.equipmentCategories, {
      for (final c in srdSeedFile('Equipment-Categories')) c['index'] as String,
    });
  });

  testWidgets('the equipment step names choices, picks and lines in Spanish', (tester) async {
    useSpanish(tester);
    await pumpWizard(
      tester,
      catalog: wizardCatalog(
        structured: true,
        backgroundEquipment: _artisanKit,
        extraCategories: const {'artisans-tools': _artisanTools},
      ),
    );
    await wizardToBackground(tester, classIndex: 'fighter');
    await wizardTap(tester, find.byKey(const Key('wizard-background')));
    await wizardTap(tester, find.text('Acólito').last);
    await wizardTap(tester, find.byKey(const Key('skill-athletics')));
    await wizardTap(tester, find.byKey(const Key('skill-perception')));
    await wizardNext(tester);
    expect(find.byKey(const Key('step-equipment')), findsOneWidget);

    expect(_within('equipment-choice-heading-2', 'Una herramienta de artesano'), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('equipment-option-2-0')));
    expect(find.byKey(const Key('equipment-category-picker')), findsOneWidget);
    expect(find.text('Herramientas de artesano'), findsOneWidget);
    expect(
      _within('equipment-category-item-alchemists-supplies', 'Suministros de alquimista'),
      findsOneWidget,
    );
    expect(
      _within('equipment-category-item-brewers-supplies', 'Suministros de cervecero'),
      findsOneWidget,
    );
    expect(find.textContaining("Alchemist's"), findsNothing);
    expect(find.textContaining("Artisan's"), findsNothing);
    await wizardTap(tester, find.byKey(const Key('equipment-category-item-alchemists-supplies')));
    await wizardTap(tester, find.byKey(const Key('equipment-category-done')));

    expect(_within('equipment-option-2-0', 'Suministros de alquimista (1/1)'), findsOneWidget);
    expect(
      _within('equipment-default-alchemists-supplies', 'Suministros de alquimista'),
      findsOneWidget,
    );
    expect(_within('equipment-default-dagger', 'Daga'), findsOneWidget);

    await wizardTap(tester, find.byKey(const Key('equipment-option-0-0')));
    await wizardTap(tester, find.byKey(const Key('equipment-option-1-1')));
    expect(find.text('Armas marciales'), findsOneWidget);
    expect(_within('equipment-category-item-longsword', 'Espada larga'), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('equipment-category-item-longsword')));
    await wizardTap(tester, find.byKey(const Key('equipment-category-item-battleaxe')));
    await wizardTap(tester, find.byKey(const Key('equipment-category-done')));

    await wizardTap(tester, find.byKey(const Key('wizard-add-item')));
    await wizardTap(tester, find.byKey(const Key('item-dagger')));
    expect(find.text('Añadido: Daga'), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('wizard-item-done')));
    expect(_within('equipment-dagger', 'Daga'), findsOneWidget);

    await wizardNext(tester);
    expect(find.byKey(const Key('step-review')), findsOneWidget);
    for (final line in ['3 × Daga', '1 × Suministros de alquimista', '1 × Espada larga']) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.textContaining('Dagger'), findsNothing);
  });
}
