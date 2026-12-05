import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';

import 'pending_sequence_fixtures.dart';

void main() {
  testWidgets('a pack change while the page is open updates the choices and keeps the picks', (
    tester,
  ) async {
    final (:characters, :hub, :router) = await sequencePump(
      tester,
      sequenceCharacter(invalid: [sequenceInvalidFeat(), sequenceInvalidStyle()]),
    );
    router.push(sequenceInvalidRoute);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('replace-replace.grappler')), findsOneWidget);
    await sequenceTapKey(tester, 'replace-option-replace.dueling-defense');

    characters.invalidPlans['ch1'] = sequenceStylePlan();
    hub.emit(const CampaignUpdated(campaignId: 'c1'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('replace-replace.grappler')), findsNothing);
    final confirm = find.byKey(const Key('invalid-choices-confirm'));
    expect(tester.widget<ButtonStyleButton>(confirm).onPressed, isNotNull);
  });

  testWidgets('a pick whose option is gone after the reload is dropped', (tester) async {
    final (:characters, :hub, :router) = await sequencePump(
      tester,
      sequenceCharacter(invalid: [sequenceInvalidStyle()]),
      plan: sequenceStylePlan(),
    );
    router.push(sequenceInvalidRoute);
    await tester.pumpAndSettle();
    await sequenceTapKey(tester, 'replace-option-replace.dueling-archery');
    final confirm = find.byKey(const Key('invalid-choices-confirm'));
    expect(tester.widget<ButtonStyleButton>(confirm).onPressed, isNotNull);

    final plan = sequenceStylePlan();
    ((plan['choices'] as List).first as Map)['options'] = [sequenceOption('defense', 'Defense')];
    characters.invalidPlans['ch1'] = plan;
    hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch1'));
    await tester.pumpAndSettle();

    expect(tester.widget<ButtonStyleButton>(confirm).onPressed, isNull);
  });
}
