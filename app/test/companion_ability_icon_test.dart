import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/icons.dart';

import 'helpers/character_fakes.dart';
import 'companion_fixtures.dart';

void main() {
  testWidgets('a companion line about the owner\'s ability shows that ability\'s icon', (
    tester,
  ) async {
    final companion = makeCompanionJson();
    final bite = (companion['attacks'] as List)[1] as Map<String, dynamic>;
    bite['attackBreakdown'] = {
      'total': 6,
      'parts': [
        {'source': 'base', 'label': 'Ataque de la bestia', 'value': 4},
        {'source': 'ability', 'label': 'Character Wisdom', 'value': 2, 'ability': 'wis'},
      ],
    };
    await pumpCompanion(tester, characters: repoCompanion(companion: companion));

    await tapCompanion(tester, 'stat-companion.attack.1');
    final icons = tester
        .widgetList<AppIcon>(
          find.descendant(
            of: find.byKey(const Key('breakdown-part-1')),
            matching: find.byType(AppIcon),
          ),
        )
        .map((w) => w.icon);
    expect(icons, [AppIcons.abilityWisdom]);
  });
}
