import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opentrpg_dnd5e/characters/ui/combat/combat_numbers.dart';
import 'package:opentrpg_dnd5e/characters/ui/senses_section.dart';

import 'helpers/character_fakes.dart';

const _sheetFromServer = <String, dynamic>{
  'senses': {
    'darkvision': {
      'value': 60,
      'breakdown': {
        'total': 60,
        'parts': [
          {
            'source': 'feature',
            'label': 'Velo de ejemplo (level 1): Table by classLevel (3)',
            'value': 60,
          },
        ],
      },
    },
  },
  'attacksPerAction': 2,
  'attacksPerActionSource': 'Velo de ejemplo (level 1)',
};

CharacterDetail _character(Map<String, dynamic> sheet) {
  final json = makeCharacterJson(status: 'Active');
  (json['sheet'] as Map<String, dynamic>).addAll(sheet);
  return CharacterDetail.fromJson(json);
}

Future<void> _pump(WidgetTester tester, CharacterDetail c) => tester.pumpWidget(
  ProviderScope(
    child: MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ListView(
          children: [
            CombatNumbersGroup(character: c, canEdit: false, isDm: false),
            SensesSection(sheet: c.sheet),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('senses and attacks per action show with their origin', (tester) async {
    await _pump(tester, _character(_sheetFromServer));
    await tester.scrollUntilVisible(
      find.byKey(const Key('senses')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Darkvision: '), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('sense-darkvision'))).data, '60 ft');
    final attacks = find.byKey(const Key('combat-attacks-per-action'));
    expect(find.descendant(of: attacks, matching: find.text('2')), findsOneWidget);
    await tester.ensureVisible(attacks);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stat-attacks-per-action')));
    await tester.pumpAndSettle();
    expect(find.text('Velo de ejemplo (level 1)'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('stat-sense-darkvision')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stat-sense-darkvision')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Velo de ejemplo (level 1): Table by classLevel (3)'),
      findsOneWidget,
    );
  });

  testWidgets('without senses and with one attack the section is not shown', (tester) async {
    await _pump(tester, _character(const {'senses': <String, dynamic>{}, 'attacksPerAction': 1}));
    expect(find.byKey(const Key('senses')), findsNothing);
    expect(find.byKey(const Key('combat-attacks-per-action')), findsNothing);
  });
}
