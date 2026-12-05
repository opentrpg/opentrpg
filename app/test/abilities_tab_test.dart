import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'characters_fixtures.dart';

FakeCharactersRepository _repo() {
  final json = makeCharacterJson();
  final sheet = json['sheet'] as Map<String, dynamic>;
  Map<String, dynamic> skill(String index, String name, String ability, int value, bool exp) => {
    'index': index,
    'name': name,
    'ability': ability,
    'value': value,
    'proficient': exp,
    'expertise': exp,
  };
  sheet['skills'] = [
    ...(sheet['skills'] as List),
    skill('acrobatics', 'Acrobatics', 'dex', 6, true),
    skill('arcana', 'Arcana', 'int', 0, false),
    skill('insight', 'Insight', 'wis', 1, false),
    skill('persuasion', 'Persuasion', 'cha', -1, false),
  ];
  return FakeCharactersRepository(characters: [json]);
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpCharactersApp(tester, characters: _repo(), location: '/characters/ch1');
  await openDetailTab(tester, 'tab-abilities');
}

void main() {
  group('abilities tab', () {
    testWidgets('the detail has Abilities, Features and Spells and no Summary or Skills', (
      tester,
    ) async {
      await _open(tester);
      for (final id in ['abilities', 'traits', 'spells']) {
        expect(find.byKey(Key('tab-$id')), findsOneWidget, reason: id);
      }
      expect(find.byKey(const Key('tab-summary')), findsNothing);
      expect(find.byKey(const Key('tab-skills')), findsNothing);
      expect(find.text('Abilities'), findsOneWidget);
      expect(find.text('Features'), findsOneWidget);
      expect(find.byKey(const Key('combat-hp')), findsNothing);
    });

    testWidgets('each ability card lists its check, save and skills in sheet order', (
      tester,
    ) async {
      await _open(tester);
      expect(find.byKey(const Key('abilities-hint')), findsOneWidget);
      const abilities = ['str', 'dex', 'con', 'int', 'wis', 'cha'];
      double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
      for (var i = 1; i < abilities.length; i++) {
        expect(top('ability-${abilities[i]}'), greaterThan(top('ability-${abilities[i - 1]}')));
      }
      Finder inCard(String ability, String key) =>
          find.descendant(of: find.byKey(Key('ability-$ability')), matching: find.byKey(Key(key)));
      expect(tester.widget<Text>(find.byKey(const Key('ability-score-str'))).data, '16');
      expect(tester.widget<Text>(find.byKey(const Key('ability-modifier-str'))).data, '+3');
      for (final key in ['check-dex', 'save-dex', 'skill-acrobatics', 'skill-stealth']) {
        expect(inCard('dex', key), findsOneWidget, reason: key);
      }
      expect(top('check-dex'), lessThan(top('save-dex')));
      expect(top('save-dex'), lessThan(top('skill-acrobatics')));
      expect(top('skill-acrobatics'), lessThan(top('skill-stealth')));
      expect(inCard('str', 'skill-athletics'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('ability-con')),
          matching: find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('skill-'),
          ),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('check-str-none')), findsOneWidget);
      expect(find.byKey(const Key('save-str-proficient')), findsOneWidget);
      expect(find.byKey(const Key('save-dex-none')), findsOneWidget);
      expect(find.byKey(const Key('skill-athletics-proficient')), findsOneWidget);
      expect(find.byKey(const Key('skill-acrobatics-expertise')), findsOneWidget);
      expect(find.byKey(const Key('skill-stealth-none')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('save-str-value'))).data, '+5');
      expect(find.byKey(const Key('abilities-legend')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the rows read Check and Saving throw; the card title names the ability', (
      tester,
    ) async {
      await _open(tester);
      for (final ability in ['str', 'dex', 'con', 'int', 'wis', 'cha']) {
        Finder inRow(String key, String text) =>
            find.descendant(of: find.byKey(Key('$key-$ability')), matching: find.text(text));
        expect(inRow('check', 'Check'), findsOneWidget, reason: ability);
        expect(inRow('save', 'Saving throw'), findsOneWidget, reason: ability);
      }
      expect(find.textContaining(' check'), findsNothing);
      expect(find.textContaining(' saving throw'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('skill-athletics')),
          matching: find.text('Athletics'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tap rolls d20 + modifier into the history; long press offers advantage', (
      tester,
    ) async {
      await _open(tester);
      await tapAndSettle(tester, find.byKey(const Key('skill-athletics')));
      expect(find.text('1d20+5'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tapAndSettle(tester, find.byKey(const Key('check-str')));
      expect(find.text('Strength check'), findsWidgets);
      expect(find.text('1d20+3'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const Key('save-dex')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mode-advantage')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const Key('mode-disadvantage')));
      expect(find.text('dis+2'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tapAndSettle(tester, find.byKey(const Key('dice-fab')));
      expect(find.byKey(const Key('history-0')), findsOneWidget);
      expect(find.byKey(const Key('history-2')), findsOneWidget);
    });

    testWidgets('the info button opens the breakdown without rolling', (tester) async {
      await _open(tester);
      await tapAndSettle(tester, find.byKey(const Key('check-str-info')));
      expect(find.byKey(const Key('breakdown-sheet')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-title'))).data, 'Strength check');
      expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, '+3');
      expect(find.text('Strength 16'), findsOneWidget);
      expect(find.byKey(const Key('dice-result-total')), findsNothing);
    });
  });
}
