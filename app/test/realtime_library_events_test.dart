import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/realtime/realtime_provider.dart';
import 'package:opentrpg_core/features/library/ui/library_page.dart';

import 'helpers/content_fakes.dart';
import 'helpers/fake_realtime_hub.dart';
import 'lore_maps_library_fixtures.dart';

void main() {
  testWidgets('the campaign library follows recommendations made on another device', (
    tester,
  ) async {
    final hub = FakeRealtimeHub();
    final library = FakeLibraryRepository(
      documents: [makeDocument(), makeDocument(id: 'd2', title: 'Bestiario')],
      recommended: ['d1'],
    );
    await pumpLoreMapsLibraryApp(
      tester,
      location: '/campaigns/c1/library',
      library: library,
      hub: hub,
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
    final link = container.listen(campaignRealtimeProvider('c1'), (_, _) {});
    addTearDown(link.close);
    await tester.pumpAndSettle();

    library.documents.add(makeDocument(id: 'd3', title: 'Atlas'));
    hub.emitJson({'type': 'library.updated', 'campaignId': 'c1', 'entityId': 'd3'});
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-doc-d3')), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-filter-recommended')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-doc-d2')), findsNothing);

    library.recommended.add('d2');
    hub.emitJson({'type': 'library.updated', 'campaignId': 'c1', 'entityId': 'd2'});
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-doc-d2')), findsOneWidget);
  });
}
