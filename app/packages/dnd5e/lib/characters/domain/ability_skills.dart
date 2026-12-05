import '../models.dart';
import 'character_format.dart';

List<({SheetSkill skill, bool listed})> abilitySkills(
  CharacterSheet sheet,
  String abilityKey,
  int modifier,
) {
  final rows = {
    for (final skill in sheet.skills)
      if (abilityKeyOf(skill.ability) == abilityKey) skill.index: skill,
  };
  return [
    for (final index in skillIndexes)
      if (skillAbilities[index] == abilityKey)
        switch (rows.remove(index)) {
          final skill? => (skill: skill, listed: true),
          null => (
            skill: SheetSkill(index: index, name: index, ability: abilityKey, value: modifier),
            listed: false,
          ),
        },
    for (final skill in rows.values) (skill: skill, listed: true),
  ];
}
