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

const _fighterWizard = [
  {'classIndex': 'fighter', 'className': 'Fighter', 'level': 3},
  {'classIndex': 'wizard', 'className': 'Wizard', 'level': 2},
];

Future<void> _pumpStatus(
  WidgetTester tester, {
  List<Map<String, dynamic>>? classes,
  List<Map<String, dynamic>> spellcasting = const [],
}) async {
  final repo = FakeCharactersRepository(
    characters: [
      makeCharacterJson(
        status: 'Active',
        combat: makeCombatJson(),
        classes: classes,
        spellcasting: spellcasting,
        breakdowns: {
          'spellSaveDc.wizard': makeBreakdownJson([
            ('base', 'Base', 8),
            ('proficiency', 'Proficiency', 2),
            ('ability', 'Intelligence (14)', 2),
            ('item', 'Example item', 1),
          ]),
          'spellAttackBonus.wizard': makeBreakdownJson([
            ('proficiency', 'Proficiency', 2),
            ('ability', 'Intelligence (14)', 2),
            ('item', 'Example item', 1),
          ]),
        },
      ),
    ],
  );
  await pumpCombat(tester, characters: repo);
  await openCombatSection(tester, 'status');
}

final _tiles = find.byWidgetPredicate(
  (w) => w.key is ValueKey<String> && RegExp(r'^spellcasting-\w+$').hasMatch(_key(w)),
);

String _key(Widget w) => (w.key! as ValueKey<String>).value;

Finder _in(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  group('spellcasting tile', () {
    testWidgets('one tile per caster: none, one, two', (tester) async {
      await _pumpStatus(tester);
      expect(_tiles, findsNothing);
      await tester.pumpWidget(const SizedBox());

      await _pumpStatus(tester, spellcasting: [_caster('wizard', 13, 5)]);
      expect(_tiles, findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await _pumpStatus(
        tester,
        classes: _fighterWizard,
        spellcasting: [_caster('fighter', 12, 4), _caster('wizard', 13, 5)],
      );
      expect(_tiles, findsNWidgets(2));
      expect(find.textContaining('Spell save DC'), findsNothing);
    });

    testWidgets('the tile reads its class, ability, save DC and attack', (tester) async {
      await _pumpStatus(
        tester,
        classes: _fighterWizard,
        spellcasting: [_caster('fighter', 12, 4), _caster('wizard', 13, 5)],
      );
      for (final (index, name, dc, attack) in [
        ('fighter', 'Fighter', 'DC 12', '+4'),
        ('wizard', 'Wizard', 'DC 13', '+5'),
      ]) {
        expect(_in('spellcasting-$index', 'Spellcasting · $name · Intelligence'), findsOneWidget);
        expect(_in('spellcasting-$index-save', 'Save against your spells'), findsOneWidget);
        expect(_in('spellcasting-$index-save', dc), findsOneWidget);
        expect(_in('spellcasting-$index-attack', 'Spell attack'), findsOneWidget);
        expect(_in('spellcasting-$index-attack', attack), findsOneWidget);
        expect(find.byKey(Key('spellcasting-$index-save-info')), findsOneWidget);
        expect(find.byKey(Key('spellcasting-$index-attack-info')), findsOneWidget);
      }
    });

    testWidgets('a row opens its breakdown with the lines and what it means', (tester) async {
      await _pumpStatus(
        tester,
        classes: _fighterWizard,
        spellcasting: [_caster('fighter', 12, 4), _caster('wizard', 13, 5)],
      );
      String text(String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

      await tapCombat(tester, 'spellcasting-wizard-save');
      expect(text('breakdown-title'), 'Save against your spells');
      expect(text('breakdown-subtitle'), 'Spellcasting · Wizard · Intelligence');
      expect(text('breakdown-total'), 'DC 13');
      for (final line in ['Base', 'Proficiency', 'Intelligence (14)', 'Example item']) {
        expect(_in('breakdown-sheet', line), findsOneWidget, reason: line);
      }
      expect(
        text('breakdown-note'),
        'A creature affected by your spell must roll this or more on its saving throw.',
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tapCombat(tester, 'spellcasting-wizard-attack-info');
      expect(text('breakdown-title'), 'Spell attack');
      expect(text('breakdown-total'), '+5');
      expect(_in('breakdown-sheet', 'Base'), findsNothing);
      expect(
        text('breakdown-note'),
        'Added to your d20 when you attack with a spell, the same for melee and ranged.',
      );
    });
  });
}
