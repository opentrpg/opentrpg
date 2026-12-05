import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/i18n/glossary.dart';

import 'helpers/spanish_locale.dart';
import 'level_up_fixtures.dart';
import 'level_up_plans_fixtures.dart';

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

void main() {
  tearDown(() => debugGlossaryLanguageOverride = null);

  testWidgets('the class step and the review name new SRD features in Spanish', (tester) async {
    useSpanish(tester);
    final plan = levelUpPlanJson(features: [levelUpFeatureJson('action-surge', 'Action Surge')])
      ..['newFeatures'] = [
        {
          'name': 'Action Surge',
          'description': <String>['Action Surge description.'],
        },
      ];
    await pumpLevelUp(tester, plan: plan);
    expect(_within('levelup-feature-action-surge', 'Oleada de acción'), findsOneWidget);
    expect(_within('levelup-feature-action-surge', 'Action Surge'), findsOneWidget);
    await levelUpNext(tester);
    await levelUpWriteHp(tester, '6');
    await levelUpNext(tester);
    expect(find.byKey(const Key('levelup-review')), findsOneWidget);
    expect(_within('levelup-new-features', 'Oleada de acción'), findsOneWidget);
  });
}
