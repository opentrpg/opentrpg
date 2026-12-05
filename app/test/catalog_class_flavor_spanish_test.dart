import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/l10n/core_l10n.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';
import 'package:opentrpg_dnd5e/catalog/ui/class_detail_page.dart';

import 'catalog_fixtures.dart';
import 'helpers/catalog_fakes.dart';
import 'helpers/spanish_locale.dart';

void main() {
  testWidgets('the catalog class page names the subclass flavor in Spanish', (tester) async {
    useSpanish(tester);
    final repository = FakeCatalogRepository(
      classDetails: {
        'cleric': const ClassDetail(
          index: 'cleric',
          name: 'Cleric',
          hitDie: 8,
          subclassLevel: 1,
          subclassFlavor: 'Divine Domain',
          savingThrows: ['wis', 'cha'],
          subclasses: [Subclass(index: 'life', name: 'Life Domain')],
          levels: [ClassLevel(level: 1)],
        ),
      },
    );
    await tester.pumpWidget(
      scopeCatalog(
        repository,
        const MaterialApp(
          localizationsDelegates: coreLocalizationsDelegates,
          home: ClassDetailPage(index: 'cleric'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining(RegExp('dominio divino', caseSensitive: false)), findsNWidgets(2));
    expect(find.textContaining(RegExp('divine', caseSensitive: false)), findsNothing);
  });
}
