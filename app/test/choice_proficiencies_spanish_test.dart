import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/character_fakes.dart';
import 'helpers/spanish_locale.dart';
import 'level_up_fixtures.dart';
import 'level_up_plans_fixtures.dart';
import 'origin_choices_fixtures.dart';

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);

void main() {
  testWidgets('an origin language option and the review name the language in Spanish', (
    tester,
  ) async {
    useSpanish(tester);
    await originToBackground(
      tester,
      background: 'Acólito',
      choices: [
        makeOriginChoiceJson(
          key: 'race.languages.instead',
          name: 'Idioma en lugar de uno repetido',
          kind: 'Language',
          options: [
            {'index': 'Dwarvish', 'name': 'Dwarvish', 'eligible': true, 'description': <String>[]},
            {'index': 'Giant', 'name': 'Giant', 'eligible': true, 'description': <String>[]},
          ],
        ),
      ],
    );
    await originNext(tester);
    expect(_within('origin-option-race.languages.instead-Giant', 'Gigante'), findsOneWidget);
    await originTap(tester, find.byKey(const Key('origin-option-race.languages.instead-Dwarvish')));
    await originNext(tester);
    await originNext(tester);
    expect(find.text('Idioma en lugar de uno repetido: Enano'), findsOneWidget);
  });

  testWidgets('level-up skill, expertise, weapon and language options are named in Spanish', (
    tester,
  ) async {
    useSpanish(tester);
    await pumpLevelUp(
      tester,
      plan: levelUpPlanJson(
        choices: [
          levelUpChoiceJson(
            'expertise',
            'Expertise',
            'Expertise',
            options: [
              levelUpOptionJson('athletics', 'Athletics'),
              levelUpOptionJson('thieves-tools', 'thieves-tools'),
            ],
          ),
          levelUpChoiceJson(
            'skill',
            'Bonus Proficiencies',
            'Skill',
            options: [levelUpOptionJson('perception', 'Perception')],
          ),
          levelUpChoiceJson(
            'weapon',
            'Weapon Proficiency',
            'Weapon',
            options: [levelUpOptionJson('longsword', 'Longsword')],
          ),
          levelUpChoiceJson(
            'language',
            'Language',
            'Language',
            options: [levelUpOptionJson('Dwarvish', 'Dwarvish')],
          ),
        ],
      ),
    );
    await levelUpNext(tester);
    await levelUpWriteHp(tester, '6');
    await levelUpNext(tester);
    expect(_within('levelup-option-expertise-athletics', 'Atletismo'), findsOneWidget);
    expect(
      _within('levelup-option-expertise-thieves-tools', 'Herramientas de ladrón'),
      findsOneWidget,
    );
    await levelUpTapKey(tester, 'levelup-option-expertise-thieves-tools');
    await levelUpNext(tester);
    expect(_within('levelup-option-skill-perception', 'Percepción'), findsOneWidget);
    await levelUpTapKey(tester, 'levelup-option-skill-perception');
    await levelUpNext(tester);
    expect(_within('levelup-option-weapon-longsword', 'Espada larga'), findsOneWidget);
    await levelUpTapKey(tester, 'levelup-option-weapon-longsword');
    await levelUpNext(tester);
    expect(_within('levelup-option-language-Dwarvish', 'Enano'), findsOneWidget);
    await levelUpTapKey(tester, 'levelup-option-language-Dwarvish');
    await levelUpNext(tester);
    expect(find.byKey(const Key('levelup-review')), findsOneWidget);
    for (final text in ['Herramientas de ladrón', 'Percepción', 'Espada larga', 'Enano']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });
}
