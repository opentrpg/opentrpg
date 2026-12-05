import 'package:material_ui/material_ui.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/catalog/data/reference_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/catalog_fakes.dart';
import 'helpers/character_fakes.dart';
import 'characters_fixtures.dart';

const _srdSkills = {
  'str': ['athletics'],
  'dex': ['acrobatics', 'sleight-of-hand', 'stealth'],
  'con': <String>[],
  'int': ['arcana', 'history', 'investigation', 'nature', 'religion', 'star-lore'],
  'wis': ['animal-handling', 'insight', 'medicine', 'perception', 'survival'],
  'cha': ['deception', 'intimidation', 'performance', 'persuasion'],
};

final _catalog = FakeCatalogRepository(
  skillList: [
    for (final MapEntry(key: ability, value: skills) in _srdSkills.entries)
      for (final skill in skills)
        Skill(index: skill, name: skill == 'star-lore' ? 'Star Lore' : skill, ability: ability),
  ],
);

void main() {
  testWidgets('each ability card lists all its catalog skills even with sparse skill rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeCharactersRepository(characters: [makeCharacterJson()]);
    await pumpCharactersApp(
      tester,
      characters: repo,
      location: '/characters/ch1',
      catalog: _catalog,
    );
    await openDetailTab(tester, 'tab-abilities');

    for (final MapEntry(key: ability, value: skills) in _srdSkills.entries) {
      for (final skill in skills) {
        expect(
          find.descendant(
            of: find.byKey(Key('ability-$ability')),
            matching: find.byKey(Key('skill-$skill')),
          ),
          findsOneWidget,
          reason: skill,
        );
      }
    }
    String value(String id) => tester.widget<Text>(find.byKey(Key('$id-value'))).data!;
    expect(value('skill-sleight-of-hand'), value('check-dex'));
    expect(value('skill-history'), value('check-int'));
    expect(find.text('Star Lore'), findsOneWidget);
    expect(find.byKey(const Key('skill-sleight-of-hand-none')), findsOneWidget);
    expect(value('skill-athletics'), '+5');
    expect(find.byKey(const Key('skill-athletics-proficient')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('skill-history-info')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('skill-history-info')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('breakdown-total'))).data, value('check-int'));
  });
}
