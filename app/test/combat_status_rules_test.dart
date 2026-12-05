import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/combat_tabs.dart';

import 'combat_fixtures.dart';

void main() {
  group('Status tab and the campaign optional rules', () {
    IconButton button(WidgetTester tester, String key) =>
        tester.widget<IconButton>(find.byKey(Key(key)));

    String value(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('inspiration-value'))).data!;

    testWidgets('a base campaign shows its one inspiration point or a dash', (tester) async {
      final repo = repoCombat();
      await pumpCombat(tester, characters: repo, role: CampaignRole.dm);
      await openCombatSection(tester, 'status');

      expect(value(tester), '1');
      expect(button(tester, 'inspiration-plus').onPressed, isNull);

      await tapCombat(tester, 'inspiration-minus');
      expect(repo.combatPatches.last.inspirationPoints, 0);
      expect(value(tester), '—');
      expect(button(tester, 'inspiration-plus').onPressed, isNotNull);
    });

    testWidgets('inspiration is capped at the campaign maximum', (tester) async {
      final repo = repoCombat(inspirationMax: 2);
      await pumpCombat(tester, characters: repo, role: CampaignRole.dm);
      await openCombatSection(tester, 'status');
      expect(value(tester), '1');

      await tapCombat(tester, 'inspiration-plus');
      expect(repo.combatPatches.last.inspirationPoints, 2);
      expect(value(tester), '2');
      expect(button(tester, 'inspiration-plus').onPressed, isNull);
    });
  });
}
