import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';
import 'package:opentrpg_dnd5e/characters/models.dart';
import 'package:opentrpg_dnd5e/characters/ui/level_up/character_choices_section.dart';

import 'helpers/character_fakes.dart';
import 'helpers/spanish_locale.dart';

Map<String, dynamic> _choice(String key, String kind, Map<String, dynamic> item) => {
  'level': 1,
  'classIndex': 'fighter',
  'key': key,
  'name': key,
  'kind': kind,
  'selected': [item],
};

Future<void> _pump(WidgetTester tester, List<Map<String, dynamic>> choices) async {
  final json = makeCharacterJson(status: 'Active')..['choices'] = choices;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: CharacterChoicesSection(character: CharacterDetail.fromJson(json))),
    ),
  );
}

Finder _subtitle(String key, String text) => find.descendant(
  of: find.byKey(Key('sheet-choice-1-$key')),
  matching: find.text(text),
);

void main() {
  testWidgets('past picks read in Spanish: SRD names through the glossary, server names as sent', (
    tester,
  ) async {
    useSpanish(tester);
    await _pump(tester, [
      _choice('example-tongue', 'Language', {'index': 'dwarvish', 'name': 'Dwarvish'}),
      _choice('example-kit', 'Tool', {'index': 'smiths-tools', 'name': "Smith's Tools"}),
      _choice('example-sense', 'Skill', {
        'index': 'insight',
        'name': 'Perspicacia',
        'originalName': 'Insight',
      }),
      _choice('example-style', 'OptionSet', {
        'index': 'example-gleam-style',
        'name': 'Estilo centelleante',
        'originalName': 'Gleam Style',
      }),
    ]);

    expect(_subtitle('example-tongue', 'Enano'), findsOneWidget);
    expect(_subtitle('example-kit', 'Herramientas de herrero'), findsOneWidget);
    expect(_subtitle('example-sense', 'Perspicacia'), findsOneWidget);
    expect(_subtitle('example-style', 'Estilo centelleante'), findsOneWidget);
    expect(find.textContaining('Dwarvish'), findsNothing);
    expect(find.textContaining("Smith's"), findsNothing);
  });

  testWidgets('in English past picks keep their names', (tester) async {
    await _pump(tester, [
      _choice('example-tongue', 'Language', {'index': 'dwarvish', 'name': 'Dwarvish'}),
      _choice('example-kit', 'Tool', {'index': 'smiths-tools', 'name': "Smith's Tools"}),
      _choice('example-sense', 'Skill', {'index': 'insight', 'name': 'Insight'}),
      _choice('example-style', 'OptionSet', {'index': 'example-gleam-style', 'name': 'Gleam Style'}),
    ]);

    expect(_subtitle('example-tongue', 'Dwarvish'), findsOneWidget);
    expect(_subtitle('example-kit', "Smith's Tools"), findsOneWidget);
    expect(_subtitle('example-sense', 'Insight'), findsOneWidget);
    expect(_subtitle('example-style', 'Gleam Style'), findsOneWidget);
  });
}
