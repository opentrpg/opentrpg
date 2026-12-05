import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/app/open_trpg_app.dart';
import 'package:opentrpg_core/core/projector/table_projector.dart';
import 'package:opentrpg_core/features/activity/dm_feed.dart';
import 'package:opentrpg_dnd5e/encounter/encounter_controller.dart';

import 'helpers/session_switch_helpers.dart';

void main() {
  testWidgets('the undo history, the DM feed and the projector start empty for the next user', (
    tester,
  ) async {
    ProviderContainer container() =>
        ProviderScope.containerOf(tester.element(find.byType(OpenTrpgApp)));
    final app = await pumpSessionSwitchApp(tester);
    await signInAs(tester, app, userA);
    await tester.pumpAndSettle();
    final before = container();
    before
        .read(encounterHistoryProvider('ca').notifier)
        .push(const EncounterUndo(description: 'Daño', changes: []));
    final feed = before.read(dmFeedProvider.notifier);
    final projector = before.read(tableProjectorProvider.notifier);

    await signOut(tester);
    await signInAs(tester, app, userB);
    await tester.pumpAndSettle();

    final after = container();
    expect(after, isNot(same(before)));
    expect(after.read(encounterHistoryProvider('ca')), isEmpty);
    expect(after.read(dmFeedProvider.notifier), isNot(same(feed)));
    expect(after.read(dmFeedProvider), isEmpty);
    expect(after.read(tableProjectorProvider.notifier), isNot(same(projector)));
    expect(after.read(tableProjectorProvider).open, isFalse);
  });
}
