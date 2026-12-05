import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';

import 'helpers/spanish_locale.dart';
import 'wizard_catalog_fixtures.dart';
import 'wizard_fixtures.dart';

StartingEquipment _kit(StartingCategoryPick pick) => StartingEquipment(
  choices: [
    StartingEquipmentChoice(
      description: 'Any example pipe',
      options: [
        StartingEquipmentOption(label: 'Any example pipe', categories: [pick]),
      ],
    ),
  ],
);

EquipmentCategory _pipes({required bool spanish}) => EquipmentCategory(
  index: 'example-pipes',
  name: spanish ? 'Flautas de ejemplo' : 'Example Pipes',
  items: [
    EquipmentCategoryItem(
      templateId: 'example-flute',
      index: 'example-flute',
      name: spanish ? 'Flauta de caña' : 'Reed Flute',
      originalName: spanish ? 'Reed Flute' : null,
    ),
    EquipmentCategoryItem(
      templateId: 'lute',
      index: 'lute',
      name: spanish ? 'Laúd de mástil' : 'Lute',
      originalName: spanish ? 'Lute' : null,
    ),
    const EquipmentCategoryItem(templateId: 'dagger', index: 'dagger', name: 'Dagger'),
  ],
);

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

Future<void> _openPicker(WidgetTester tester, {required bool spanish}) async {
  final pick = StartingCategoryPick(
    category: 'example-pipes',
    name: spanish ? 'Flautas de ejemplo' : 'Example Pipes',
    originalName: spanish ? 'Example Pipes' : null,
  );
  await pumpWizard(
    tester,
    catalog: wizardCatalog(
      structured: true,
      backgroundEquipment: _kit(pick),
      extraCategories: {'example-pipes': _pipes(spanish: spanish)},
    ),
  );
  await wizardToBackground(tester, classIndex: 'fighter');
  await wizardTap(tester, find.byKey(const Key('wizard-background')));
  await wizardTap(tester, find.text(spanish ? 'Acólito' : 'Acolyte').last);
  await wizardTap(tester, find.byKey(const Key('skill-athletics')));
  await wizardTap(tester, find.byKey(const Key('skill-perception')));
  await wizardNext(tester);
  await wizardTap(tester, find.byKey(const Key('equipment-option-2-0')));
  expect(find.byKey(const Key('equipment-category-picker')), findsOneWidget);
}

void main() {
  testWidgets('the picker keeps the server names of pack items and translates SRD ones', (
    tester,
  ) async {
    useSpanish(tester);
    await _openPicker(tester, spanish: true);

    expect(find.text('Flautas de ejemplo'), findsOneWidget);
    expect(_within('equipment-category-item-example-flute', 'Flauta de caña'), findsOneWidget);
    expect(_within('equipment-category-item-lute', 'Laúd de mástil'), findsOneWidget);
    expect(_within('equipment-category-item-dagger', 'Daga'), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('equipment-category-item-lute')));
    await wizardTap(tester, find.byKey(const Key('equipment-category-done')));
    expect(_within('equipment-option-2-0', 'Laúd de mástil (1/1)'), findsOneWidget);
  });

  testWidgets('in English the picker shows the names as sent', (tester) async {
    await _openPicker(tester, spanish: false);

    expect(find.text('Example Pipes'), findsOneWidget);
    expect(_within('equipment-category-item-example-flute', 'Reed Flute'), findsOneWidget);
    expect(_within('equipment-category-item-lute', 'Lute'), findsOneWidget);
    expect(_within('equipment-category-item-dagger', 'Dagger'), findsOneWidget);
  });
}
