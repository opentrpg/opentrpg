import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/styled_card.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';

import 'helpers/character_fakes.dart';
import 'characters_fixtures.dart';

Future<void> _openStatus(WidgetTester tester) async {
  await tapAndSettle(tester, find.byKey(const Key('tab-combat')));
  await tapAndSettle(tester, find.byKey(const Key('combat-tab-status')));
}

void main() {
  group('detailed sheet', () {
    testWidgets('shows the modifiers and computed values of the DTO', (tester) async {
      final repository = FakeCharactersRepository(characters: [makeCharacterJson()]);
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');

      Finder inCard(String key, String text) =>
          find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

      expect(inCard('ability-str', '+3'), findsWidgets);
      expect(inCard('ability-str', '16'), findsOneWidget);
      expect(inCard('save-str', '+5'), findsOneWidget);
      expect(find.byKey(const Key('save-str-proficient')), findsOneWidget);
      expect(find.byKey(const Key('save-dex-none')), findsOneWidget);
      expect(find.text('Human · Fighter 3 · Level 3'), findsOneWidget);

      await _openStatus(tester);
      expect(inCard('combat-ac', '17'), findsOneWidget);
      expect(inCard('combat-initiative', '+2'), findsOneWidget);
      expect(find.byKey(const Key('combat-max-hp')), findsNothing);
      expect(find.text('Max HP'), findsNothing);
      expect(inCard('combat-perception', '11'), findsOneWidget);
      expect(find.byKey(const Key('tile-hp-current')), findsNothing);
      expect(find.byKey(const Key('tile-temp-hp')), findsNothing);
    });

    testWidgets('the combat numbers are rows of equal tiles, three on the phone', (tester) async {
      final repository = FakeCharactersRepository(characters: [makeCharacterJson()]);
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');
      await _openStatus(tester);
      tester.view.physicalSize = const Size(400, 1600);
      await tester.pumpAndSettle();

      const keys = [
        'combat-ac',
        'combat-initiative',
        'combat-speed',
        'combat-perception',
        'combat-proficiency',
        'combat-inspiration',
      ];
      final grid = find.byKey(const Key('combat-numbers'));
      for (final key in keys) {
        expect(
          find.descendant(of: grid, matching: find.byKey(Key(key))),
          findsOneWidget,
          reason: key,
        );
      }
      expect(find.descendant(of: grid, matching: find.byType(StyledCard)), findsOneWidget);
      Rect rect(String key) => tester.getRect(find.byKey(Key(key)));
      expect({for (final k in keys.take(3)) rect(k).top}.length, 1);
      expect(rect(keys[3]).top, greaterThan(rect(keys[0]).bottom - 1));
      expect(rect(keys[3]).left, rect(keys[0]).left);
      expect({for (final k in keys) rect(k).width.round()}.length, 1);
      expect({for (final k in keys.take(3)) rect(k).height.round()}.length, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the override icon shows the note on long press', (tester) async {
      final repository = FakeCharactersRepository(
        characters: [
          makeCharacterJson(
            overriddenFields: ['armorClass'],
            overrides: [
              {'field': 'armorClass', 'value': 17, 'note': 'Armadura encantada'},
            ],
          ),
        ],
      );
      await pumpCharactersApp(tester, characters: repository, location: '/characters/ch1');
      await _openStatus(tester);

      expect(find.byKey(const Key('override-armorClass')), findsOneWidget);
      expect(find.byKey(const Key('override-speed')), findsNothing);
      await tester.longPress(find.byKey(const Key('override-armorClass')));
      await tester.pumpAndSettle();
      expect(find.text('Armadura encantada'), findsOneWidget);
    });

    test('CharacterSheet.fromJson reads breakdowns and itemEffects', () {
      final sheet = CharacterSheet.fromJson({
        'itemEffects': [
          {'itemName': 'Guantes ágiles', 'kind': 'AbilityBonus', 'target': 'dex', 'value': 3},
          {'itemName': 'Capa', 'kind': 'SaveBonus', 'target': null, 'value': 1},
        ],
        'breakdowns': {
          'ability.dex': makeBreakdownJson([('base', 'Base', 14), ('item', 'Guantes ágiles', 3)]),
          'armorClass': {'total': 12, 'parts': <Object>[]},
        },
      });
      expect(sheet.itemEffects, hasLength(2));
      expect(sheet.itemEffects.first.itemName, 'Guantes ágiles');
      expect(sheet.itemEffects.first.kind, 'AbilityBonus');
      expect(sheet.itemEffects.first.target, 'dex');
      expect(sheet.itemEffects.first.value, 3);
      expect(sheet.itemEffects.last.target, isNull);
      final dex = sheet.breakdown('ability.dex')!;
      expect(dex.total, 17);
      expect(dex.parts.map((p) => (p.source, p.label, p.value)), [
        ('base', 'Base', 14),
        ('item', 'Guantes ágiles', 3),
      ]);
      expect(dex.hasItemOrOverride, isTrue);
      expect(sheet.breakdown('armorClass')!.hasItemOrOverride, isFalse);
      expect(sheet.breakdown('speed'), isNull);
      final bare = CharacterSheet.fromJson(const {});
      expect(bare.itemEffects, isEmpty);
      expect(bare.breakdowns, isEmpty);
    });
  });
}
