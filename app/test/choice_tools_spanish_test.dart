import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/character_fakes.dart';
import 'helpers/spanish_locale.dart';
import 'level_up_fixtures.dart';
import 'level_up_plans_fixtures.dart';
import 'origin_choices_fixtures.dart';

Map<String, dynamic> _option(String index, String name, {String? originalName}) => {
  'index': index,
  'name': name,
  'eligible': true,
  'description': <String>[],
  'originalName': ?originalName,
};

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

void main() {
  testWidgets('origin tool options and the review name the tools in Spanish', (tester) async {
    useSpanish(tester);
    await originToBackground(
      tester,
      background: 'Acólito',
      choices: [
        makeOriginChoiceJson(
          key: 'race.tools',
          name: 'Herramientas (raza)',
          kind: 'Tool',
          options: [
            _option('alchemists-supplies', "Alchemist's Supplies"),
            _option('lute', 'Lute'),
            _option('example-pipes', 'Gaita de ejemplo', originalName: 'Example pipes'),
          ],
        ),
      ],
    );
    await originNext(tester);
    expect(find.byKey(const Key('step-origin')), findsOneWidget);
    expect(_within('origin-option-race.tools-lute', 'Laúd'), findsOneWidget);
    expect(_within('origin-option-race.tools-example-pipes', 'Gaita de ejemplo'), findsOneWidget);
    expect(_within('origin-option-race.tools-example-pipes', 'Example pipes'), findsOneWidget);
    await originTap(tester, find.byKey(const Key('origin-option-race.tools-alchemists-supplies')));
    await originNext(tester);
    await originNext(tester);
    expect(find.byKey(const Key('step-review')), findsOneWidget);
    expect(find.text('Herramientas (raza): Suministros de alquimista'), findsOneWidget);
  });

  testWidgets('a level-up tool choice names options, grants and the review in Spanish', (
    tester,
  ) async {
    useSpanish(tester);
    await pumpLevelUp(
      tester,
      plan: levelUpPlanJson(
        choices: [
          {
            ...levelUpChoiceJson(
              'tools',
              'Tool Proficiency',
              'Tool',
              replace: replaceEveryLevelJson,
              options: [
                levelUpOptionJson('lute', 'Lute'),
                levelUpOptionJson('dice-set', 'Dice Set'),
              ],
              known: [
                {'index': 'brewers-supplies', 'name': "Brewer's Supplies"},
              ],
            ),
            'fixed': [
              {'index': 'thieves-tools', 'name': "Thieves' Tools"},
            ],
          },
        ],
      ),
    );
    await levelUpNext(tester);
    await levelUpWriteHp(tester, '6');
    await levelUpNext(tester);
    expect(_within('levelup-option-tools-lute', 'Laúd'), findsOneWidget);
    expect(_within('levelup-option-tools-dice-set', 'Juego de dados'), findsOneWidget);
    expect(find.text('Concedido: Herramientas de ladrón'), findsOneWidget);
    expect(
      _within('levelup-replace-tools-brewers-supplies', 'Suministros de cervecero'),
      findsOneWidget,
    );
    await levelUpTapKey(tester, 'levelup-replace-tools-brewers-supplies');
    await levelUpTapKey(tester, 'levelup-option-tools-lute');
    await levelUpTapKey(tester, 'levelup-option-tools-dice-set');
    await levelUpNext(tester);
    expect(find.byKey(const Key('levelup-review')), findsOneWidget);
    expect(
      find.text('Laúd, Juego de dados · sustituye a Suministros de cervecero'),
      findsOneWidget,
    );
  });
}
