import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/l10n/device_locale.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';
import 'package:opentrpg_dnd5e/l10n/dnd5e_localizations.dart';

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
  ],
);

void main() {
  test('texts built without a widget follow the language the app resolves', () {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.localesTestValue = const [Locale('pt', 'BR'), Locale('es', 'AR')];
    addTearDown(binding.platformDispatcher.clearLocalesTestValue);
    expect(deviceLocale(), const Locale('es'));
  });

  testWidgets('the wizard errors and the personality notice read in Spanish', (tester) async {
    useSpanish(tester);
    final es = lookupDnd5eLocalizations(const Locale('es'));
    await pumpWizard(
      tester,
      size: const Size(412, 915),
      catalog: wizardCatalog(
        structured: true,
        backgroundEquipment: _artisanKit,
        extraCategories: const {'artisans-tools': _artisanTools},
      ),
    );
    await wizardTap(tester, find.byKey(const Key('wizard-next')));
    expect(find.text(es.wizardControllerEnterName), findsWidgets);

    await wizardToBackground(tester, classIndex: 'fighter');
    await wizardTap(tester, find.byKey(const Key('wizard-background')));
    await wizardTap(tester, find.text('Acólito').last);
    await wizardTap(tester, find.byKey(const Key('skill-athletics')));
    await wizardTap(tester, find.byKey(const Key('skill-perception')));
    await wizardNext(tester);
    final notice = es.wizardControllerPersonalityIncomplete(
      2,
      '${es.wizardControllerMissingTraits}, ${es.wizardControllerMissingIdeal}, '
      '${es.wizardControllerMissingBond}${es.wizardControllerAnd}${es.wizardControllerMissingFlaw}',
    );
    expect(find.text(notice), findsOneWidget);

    await wizardTap(tester, find.byKey(const Key('equipment-option-2-0')));
    final done = find.byKey(const Key('equipment-category-done'));
    final label = tester.renderObject<RenderParagraph>(
      find.descendant(of: done, matching: find.text(es.wizardEquipmentDone)),
    );
    expect(label.size.width, closeTo(label.getMaxIntrinsicWidth(double.infinity), 0.01));
    expect(label.didExceedMaxLines, isFalse);
    expect(tester.getRect(done).right, lessThanOrEqualTo(412));
  });
}
