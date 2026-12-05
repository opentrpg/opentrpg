import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/character_fakes.dart';
import 'helpers/spanish_locale.dart';
import 'level_up_fixtures.dart';
import 'level_up_plans_fixtures.dart';
import 'origin_choices_fixtures.dart';

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

Map<String, dynamic> _option(String index, String name) => {
  'index': index,
  'name': name,
  'eligible': true,
  'description': <String>[],
};

void main() {
  testWidgets('a first-level class option choice is titled through the glossary', (tester) async {
    useSpanish(tester);
    await originToBackground(
      tester,
      background: 'Acólito',
      choices: [
        makeOriginChoiceJson(
          key: 'class.fighting-style',
          name: 'Fighting Style',
          kind: 'OptionSet',
          source: 'class',
          classIndex: 'fighter',
          level: 1,
          options: [_option('archery', 'Archery'), _option('defense', 'Defense')],
        ),
      ],
    );
    await originNext(tester);
    expect(_within('origin-choice-class.fighting-style', 'Estilo de combate'), findsOneWidget);
    await originNext(tester);
    expect(find.textContaining('Estilo de combate: '), findsOneWidget);
    await originTap(tester, find.byKey(const Key('origin-option-class.fighting-style-archery')));
    await originNext(tester);
    await originNext(tester);
    expect(find.text('Estilo de combate: Archery'), findsOneWidget);
  });

  testWidgets('level-up subclass and feature options use their glossary names', (tester) async {
    useSpanish(tester);
    await pumpLevelUp(
      tester,
      plan: levelUpPlanJson(
        choices: [
          levelUpChoiceJson(
            'subclass',
            'Martial Archetype',
            'Subclass',
            options: [levelUpOptionJson('champion', 'Champion')],
          ),
          levelUpChoiceJson(
            'hunter-15',
            "Superior Hunter's Defense",
            'OptionSet',
            options: [
              levelUpOptionJson('evasion', 'Evasion'),
              levelUpOptionJson('stand-against-the-tide', 'Stand Against the Tide'),
            ],
          ),
        ],
      ),
    );
    await levelUpNext(tester);
    await levelUpWriteHp(tester, '6');
    await levelUpNext(tester);
    expect(_within('levelup-option-subclass-champion', 'Campeón'), findsOneWidget);
    await levelUpTapKey(tester, 'levelup-option-subclass-champion');
    await levelUpNext(tester);
    expect(_within('levelup-option-hunter-15-evasion', 'Evasión'), findsOneWidget);
    expect(
      _within('levelup-option-hunter-15-stand-against-the-tide', 'Stand Against the Tide'),
      findsOneWidget,
    );
    await levelUpTapKey(tester, 'levelup-option-hunter-15-evasion');
    await levelUpNext(tester);
    expect(find.byKey(const Key('levelup-review')), findsOneWidget);
    expect(find.text('Campeón'), findsOneWidget);
    expect(find.text('Evasión'), findsOneWidget);
  });
}
