import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:opentrpg_dnd5e/characters/ui/level_up/character_choices_section.dart';
import 'package:opentrpg_dnd5e/i18n/glossary.dart';

import 'helpers/character_fakes.dart';
import 'helpers/glossary_helpers.dart';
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
  test('every SRD favored enemy, favored terrain and dragon ancestor has a Spanish name', () {
    final file = File('${srdSeed().path}/option-sets.json');
    final sets = (jsonDecode(file.readAsStringSync())['sets'] as List).cast<Map<String, dynamic>>();
    const named = {'favored-enemies', 'natural-explorer-terrains', 'dragon-ancestors'};
    final indexes = [
      for (final s in sets)
        if (named.contains(s['setId']))
          for (final o in (s['options'] as List).cast<Map<String, dynamic>>()) o['index'] as String,
    ];
    expect(indexes, hasLength(31));
    expectCovered(GlossaryGroup.classOptions, indexes);
  });

  testWidgets('a first-level dragon ancestor reads in Spanish in creation', (tester) async {
    useSpanish(tester);
    await originToBackground(
      tester,
      background: 'Acólito',
      choices: [
        makeOriginChoiceJson(
          key: 'class.dragon-ancestor',
          name: 'Dragon Ancestor',
          kind: 'OptionSet',
          source: 'class',
          classIndex: 'sorcerer',
          level: 1,
          options: [
            _option('dragon-ancestor-black---acid-damage', 'Black (Acid)'),
            _option('dragon-ancestor-red---fire-damage', 'Red (Fire)'),
          ],
        ),
      ],
    );
    await originNext(tester);
    await originNext(tester);
    const option = 'origin-option-class.dragon-ancestor-dragon-ancestor-black---acid-damage';
    expect(_within(option, 'Negro (ácido)'), findsOneWidget);
    expect(find.textContaining('Black'), findsNothing);
  });

  testWidgets('level-up favored enemies and terrains read in Spanish', (tester) async {
    useSpanish(tester);
    await pumpLevelUp(
      tester,
      plan: levelUpPlanJson(
        choices: [
          levelUpChoiceJson(
            'favored-enemy',
            'Favored Enemy',
            'OptionSet',
            options: [
              levelUpOptionJson('favored-enemy-aberrations', 'Aberrations'),
              levelUpOptionJson('favored-enemy-undead', 'Undead'),
            ],
          ),
          levelUpChoiceJson(
            'natural-explorer',
            'Natural Explorer',
            'OptionSet',
            options: [levelUpOptionJson('natural-explorer-arctic', 'Arctic')],
          ),
        ],
      ),
    );
    await levelUpNext(tester);
    await levelUpWriteHp(tester, '6');
    await levelUpNext(tester);
    expect(
      _within('levelup-option-favored-enemy-favored-enemy-aberrations', 'Aberraciones'),
      findsOneWidget,
    );
    expect(
      _within('levelup-option-favored-enemy-favored-enemy-undead', 'Muertos vivientes'),
      findsOneWidget,
    );
    await levelUpTapKey(tester, 'levelup-option-favored-enemy-favored-enemy-aberrations');
    await levelUpNext(tester);
    expect(
      _within('levelup-option-natural-explorer-natural-explorer-arctic', 'Ártico'),
      findsOneWidget,
    );
  });

  testWidgets('past class option picks read in Spanish on the sheet', (tester) async {
    useSpanish(tester);
    final json = makeCharacterJson(status: 'Active')
      ..['choices'] = [
        {
          'level': 1,
          'classIndex': 'ranger',
          'key': 'natural-explorer',
          'name': 'Natural Explorer',
          'kind': 'OptionSet',
          'selected': [
            {'index': 'natural-explorer-arctic', 'name': 'Arctic'},
          ],
        },
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: CharacterChoicesSection(character: CharacterDetail.fromJson(json))),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('sheet-choice-1-natural-explorer')),
        matching: find.text('Ártico'),
      ),
      findsOneWidget,
    );
  });
}
