import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/character_fakes.dart';
import 'helpers/fakes.dart';
import 'characters_fixtures.dart';

void main() {
  group('detailed sheet', () {
    testWidgets('the owner in draft sees send to DM while a player does not see activate', (
      tester,
    ) async {
      final repository = FakeCharactersRepository(characters: [makeCharacterJson()]);
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');

      expect(find.text('Edit sheet'), findsOneWidget);
      expect(find.text('Send to DM'), findsOneWidget);
      expect(find.text('Activate'), findsNothing);

      await tester.tap(find.byKey(const Key('character-submit')));
      await tester.pumpAndSettle();
      expect(repository.submitted, ['ch1']);
      expect(find.text('Sent to the DM for approval'), findsOneWidget);
      expect(find.text('Send to DM'), findsNothing);
      expect(find.text('1 pending request'), findsOneWidget);
    });

    testWidgets('a player with an active character sees neither activate nor send', (tester) async {
      final repository = FakeCharactersRepository(
        characters: [makeCharacterJson(status: 'Active')],
      );
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');

      expect(find.text('Edit sheet'), findsOneWidget);
      expect(find.text('Activate'), findsNothing);
      expect(find.text('Send to DM'), findsNothing);
      expect(find.byKey(const Key('character-menu')), findsNothing);
    });

    testWidgets('the DM activates a draft character', (tester) async {
      final repository = FakeCharactersRepository(
        isDm: true,
        characters: [makeCharacterJson(ownerUserId: 'p2')],
      );
      await pumpCharactersApp(
        tester,
        characters: repository,
        location: '/characters/ch1',
        role: CampaignRole.dm,
      );

      expect(find.text('Activate'), findsOneWidget);
      expect(find.text('Send to DM'), findsNothing);
      await tester.tap(find.byKey(const Key('character-activate')));
      await tester.pumpAndSettle();

      expect(repository.activated, ['ch1']);
      expect(find.text('Character activated.'), findsOneWidget);
      expect(find.text('Activate'), findsNothing);
      expect(find.text('Active'), findsOneWidget);
    });

    testWidgets('deleting asks for confirmation', (tester) async {
      final repository = FakeCharactersRepository(characters: [makeCharacterJson()]);
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');

      await tester.tap(find.byKey(const Key('character-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-action')));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['ch1']);
      expect(find.text('Character deleted.'), findsOneWidget);
    });

    testWidgets('a 403 is shown in Spanish with retry', (tester) async {
      final repository = FakeCharactersRepository(characters: [makeCharacterJson()])
        ..error = dioError(403);
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');

      expect(
        find.text('You do not have permission to do that with this character.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
