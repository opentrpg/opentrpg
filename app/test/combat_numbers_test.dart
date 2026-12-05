import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/character_fakes.dart';
import 'helpers/combat_tabs.dart';

import 'combat_fixtures.dart';

Map<String, dynamic> _caster(String index, int dc, int attack) => {
  'classIndex': index,
  'ability': 'int',
  'saveDc': dc,
  'attackBonus': attack,
};

Future<void> _pumpStatus(
  WidgetTester tester, {
  List<Map<String, dynamic>>? classes,
  List<Map<String, dynamic>> spellcasting = const [],
  List<Map<String, dynamic>> resistances = const [],
  Map<String, dynamic> sheetExtra = const {},
  Map<String, dynamic> breakdowns = const {},
  List<Map<String, dynamic>> counters = const [],
}) async {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeCharactersRepository(
    characters: [
      makeCharacterJson(
        status: 'Active',
        combat: {...makeCombatJson(), 'counters': counters},
        classes: classes,
        spellcasting: spellcasting,
        resistances: resistances,
        sheetExtra: sheetExtra,
        breakdowns: breakdowns,
      ),
    ],
  );
  await pumpCombat(tester, characters: repo);
  await openCombatSection(tester, 'status');
}

String _label(WidgetTester tester, String tile, String text) => tester
    .widget<Text>(find.descendant(of: find.byKey(Key(tile)), matching: find.text(text)))
    .data!;

void main() {
  group('combat numbers', () {
    testWidgets('a multiclass caster gets one DC and one attack per casting class', (tester) async {
      await _pumpStatus(
        tester,
        classes: [
          {'classIndex': 'wizard', 'className': 'Wizard', 'level': 3},
          {'classIndex': 'cleric', 'className': 'Cleric', 'level': 2},
        ],
        spellcasting: [_caster('wizard', 13, 5), _caster('cleric', 12, 4)],
        breakdowns: {
          'spellSaveDc.wizard': makeBreakdownJson([
            ('base', 'Base', 8),
            ('ability', 'Intelligence', 3),
            ('proficiency', 'Proficiency', 2),
          ]),
        },
      );
      for (final index in ['wizard', 'cleric']) {
        final name = index == 'wizard' ? 'Wizard' : 'Cleric';
        expect(_label(tester, 'combat-spell-dc-$index', 'Spell save DC'), isNotEmpty);
        expect(_label(tester, 'combat-spell-dc-$index', name), isNotEmpty);
        expect(
          _label(tester, 'combat-spell-attack-$index', 'Spell attack (melee and ranged)'),
          isNotEmpty,
        );
        expect(_label(tester, 'combat-spell-attack-$index', name), isNotEmpty);
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('combat-spell-attack-cleric')),
          matching: find.text('+4'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('stat-spellSaveDc.wizard')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('breakdown-title'))).data,
        'Spell save DC · Wizard',
      );
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, '13');
      expect(find.text('Intelligence'), findsOneWidget);
    });

    testWidgets('a single caster reads the owner labels; a non-caster has no DC or attack', (
      tester,
    ) async {
      await _pumpStatus(tester, spellcasting: [_caster('wizard', 13, 5)]);
      expect(find.text('Spell save DC'), findsOneWidget);
      expect(find.text('Spell attack (melee and ranged)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await _pumpStatus(tester);
      expect(find.byKey(const Key('combat-numbers')), findsOneWidget);
      expect(find.textContaining('Spell save DC'), findsNothing);
      expect(find.textContaining('Spell attack'), findsNothing);
    });

    testWidgets('Status reads numbers, defenses, conditions and then counters', (tester) async {
      await _pumpStatus(
        tester,
        resistances: [
          {'damageType': 'poison', 'source': 'race', 'label': 'Dwarven Resilience'},
        ],
        counters: [
          {'key': 'tally', 'name': 'Tally', 'value': 2, 'max': 10},
        ],
      );
      final order = ['combat-numbers', 'defenses', 'combat-conditions', 'combat-counters'];
      double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
      for (var i = 1; i < order.length; i++) {
        expect(top(order[i]), greaterThan(top(order[i - 1])), reason: order[i]);
      }
    });

    testWidgets('the defenses show their chips and hide when empty', (tester) async {
      await _pumpStatus(
        tester,
        resistances: [
          {'damageType': 'poison', 'source': 'race', 'label': 'Dwarven Resilience'},
        ],
        sheetExtra: {
          'conditionImmunities': [
            {'type': 'charmed', 'source': 'race', 'label': ''},
          ],
        },
      );
      final defenses = find.byKey(const Key('defenses'));
      expect(defenses, findsOneWidget);
      expect(
        find.descendant(of: defenses, matching: find.byKey(const Key('resistance-poison'))),
        findsOneWidget,
      );
      final resistance = tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(const Key('resistance-poison')),
              matching: find.byType(Text),
            ),
          )
          .data!;
      expect(resistance, startsWith('Resistance: '));
      expect(resistance, endsWith(' · Dwarven Resilience'));
      expect(find.textContaining('Immune to '), findsOneWidget);
      expect(
        tester.getTopLeft(defenses).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('combat-numbers'))).dy),
      );
      await tester.pumpWidget(const SizedBox());

      await _pumpStatus(tester);
      expect(find.byKey(const Key('defenses')), findsNothing);
    });
  });
}
