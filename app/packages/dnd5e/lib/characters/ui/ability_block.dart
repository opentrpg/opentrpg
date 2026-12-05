import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/theme/icon_label.dart';
import 'package:opentrpg_core/core/theme/big_number.dart';
import 'package:opentrpg_core/core/theme/icons.dart';
import 'package:opentrpg_core/core/theme/styled_card.dart';
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/breakdown.dart';
import 'package:opentrpg_core/core/ui/stat_value.dart';

import '../../catalog/data/reference_models.dart';
import '../../catalog/domain/catalog_format.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../../ui/rule_icons.dart';
import '../domain/ability_skills.dart';
import '../domain/character_format.dart';
import '../models.dart';
import 'override_mark.dart';
import 'roll_row.dart';

class AbilityBlock extends StatelessWidget {
  const AbilityBlock({
    super.key,
    required this.character,
    required this.abilityKey,
    this.skills = const [],
  });

  final CharacterDetail character;
  final String abilityKey;
  final Iterable<Skill> skills;

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    final theme = Theme.of(context);
    final sheet = character.sheet;
    final ability = sheet.ability(abilityKey);
    final name = abilityLabel(l, abilityKey);
    final save = sheet.savingThrows[abilityKey];
    final rolls = abilitySkills(sheet, abilityKey, ability.modifier, skills)
      ..sort(
        (a, b) => skillLabel(
          l,
          a.skill.index,
          a.skill.name,
        ).compareTo(skillLabel(l, b.skill.index, b.skill.name)),
      );
    final checkBreakdown = ValueBreakdown(
      total: ability.modifier,
      parts: [
        BreakdownPart(
          source: 'ability',
          label: l.abilitiesScorePart(name, ability.score),
          value: ability.modifier,
        ),
      ],
    );
    final rows = <Widget>[
      RollRow(
        id: 'check-$abilityKey',
        character: character,
        label: l.abilitiesCheck,
        rollLabel: l.sheetAbilityCheck(name),
        value: ability.modifier,
        proficiency: RollProficiency.none,
        breakdown: checkBreakdown,
      ),
      RollRow(
        id: 'save-$abilityKey',
        character: character,
        label: l.abilitiesSavingThrow,
        rollLabel: l.sheetSaveRoll(name),
        value: save?.value ?? ability.modifier,
        proficiency: (save?.proficient ?? false)
            ? RollProficiency.proficient
            : RollProficiency.none,
        breakdown: sheet.breakdown('save.$abilityKey'),
        statKey: 'save.$abilityKey',
      ),
      for (final (:skill, :listed) in rolls)
        RollRow(
          id: 'skill-${skill.index}',
          character: character,
          label: skillLabel(l, skill.index, skill.name),
          rollLabel: skillLabel(l, skill.index, skill.name),
          value: skill.value,
          proficiency: skill.expertise
              ? RollProficiency.expertise
              : skill.proficient
              ? RollProficiency.proficient
              : RollProficiency.none,
          breakdown: listed ? sheet.breakdown('skill.${skill.index}') : checkBreakdown,
          statKey: listed ? 'skill.${skill.index}' : null,
        ),
    ];
    return StyledCard(
      key: Key('ability-$abilityKey'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconLabel(
                      abilityIcon(abilityKey) ?? AppIcons.dice,
                      name,
                      key: Key('ability-label-$abilityKey'),
                      size: 20,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                StatValue(
                  statKey: 'ability.$abilityKey',
                  textKey: Key('ability-score-$abilityKey'),
                  title: name,
                  text: '${ability.score}',
                  breakdown: sheet.breakdown('ability.$abilityKey'),
                  style: BigNumber.valueStyle(context, compact: true),
                ),
                OverrideMark(character: character, field: 'ability.$abilityKey'),
                const SizedBox(width: 8),
                Text(
                  formatModifier(ability.modifier),
                  key: Key('ability-modifier-$abilityKey'),
                  style: theme.textTheme.titleMedium?.copyWith(color: context.tokens.boneMuted),
                ),
              ],
            ),
          ),
          for (final row in rows) ...[const Divider(height: 1), row],
        ],
      ),
    );
  }
}
