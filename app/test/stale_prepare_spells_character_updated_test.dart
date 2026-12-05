import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_events.dart';

import 'helpers/character_fakes.dart';
import 'spell_preparation_fixtures.dart';

void main() {
  group('prepare spells page', () {
    testWidgets('a character.updated that raises the prepared maximum reaches the open page', (
      tester,
    ) async {
      final (:characters, :hub, router: _) = await pumpPrepare(tester);
      expect(find.byKey(const Key('prepare-spells')), findsOneWidget);
      expect(find.text('0 of 2'), findsOneWidget);

      characters.preparations['ch1'] = makePreparationJson(max: 3);
      hub.emit(const CharacterUpdated(campaignId: 'c1', characterId: 'ch1'));
      await tester.pumpAndSettle();

      expect(find.text('0 of 3'), findsOneWidget);
    });
  }, skip: 'stale-screens audit: D5E-03');
}
