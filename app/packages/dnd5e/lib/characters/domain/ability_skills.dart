import '../../catalog/data/reference_models.dart';
import '../models.dart';
import 'character_format.dart';

List<({SheetSkill skill, bool listed})> abilitySkills(
  CharacterSheet sheet,
  String abilityKey,
  int modifier,
  Iterable<Skill> catalog,
) {
  final rows = {
    for (final skill in sheet.skills)
      if (abilityKeyOf(skill.ability) == abilityKey) skill.index: skill,
  };
  return [
    for (final skill in catalog)
      if (abilityKeyOf(skill.ability ?? '') == abilityKey)
        switch (rows.remove(skill.index)) {
          final row? => (skill: row, listed: true),
          null => (
            skill: SheetSkill(
              index: skill.index,
              name: skill.name,
              ability: abilityKey,
              value: modifier,
            ),
            listed: false,
          ),
        },
    for (final skill in rows.values) (skill: skill, listed: true),
  ];
}
