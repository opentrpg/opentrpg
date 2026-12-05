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

void main() {
  group('combat numbers', () {
    testWidgets('each spellcasting tile spans the grid between the number rows', (tester) async {
      await _pumpStatus(
        tester,
        classes: [
          {'classIndex': 'wizard', 'className': 'Wizard', 'level': 3},
          {'classIndex': 'cleric', 'className': 'Cleric', 'level': 2},
        ],
        spellcasting: [_caster('wizard', 13, 5), _caster('cleric', 12, 4)],
      );
      Rect rect(String key) => tester.getRect(find.byKey(Key(key)));
      for (final index in ['wizard', 'cleric']) {
        expect(rect('spellcasting-$index').width, closeTo(rect('combat-numbers').width - 2, 2));
        expect(rect('spellcasting-$index').top, greaterThan(rect('combat-speed').bottom - 1));
        expect(rect('spellcasting-$index').bottom, lessThan(rect('combat-perception').top + 1));
      }
      expect(find.textContaining('Spell save DC'), findsNothing);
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
