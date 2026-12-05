import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/components.dart' show SectionHeader;
import 'package:opentrpg_core/core/theme/icons.dart';
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/number_tiles.dart';
import 'package:opentrpg_core/core/units/measure_units.dart';
import 'package:opentrpg_core/features/dice/ui/dice_sheet.dart';

import '../../../catalog/data/beast_json.dart' show withSpeedTags;
import '../../../catalog/domain/catalog_format.dart';
import '../../../dice/d20_rolls.dart';
import '../../../l10n/dnd5e_l10n.dart';
import '../../../ui/measure_format.dart';
import '../../domain/character_format.dart';
import '../../models.dart';
import '../override_mark.dart';
import '../spellcasting_row.dart' show spellSourceLabel;
import 'combat_inspiration_tile.dart';
import 'combat_support.dart';

class CombatNumbersGroup extends StatelessWidget {
  const CombatNumbersGroup({
    super.key,
    required this.character,
    required this.canEdit,
    required this.isDm,
  });

  final CharacterDetail character;
  final bool canEdit;
  final bool isDm;

  String _distance(int feet) => measureNumber(usesMetric ? feetToMeters(feet) : feet);

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    final c = character;
    final sheet = c.sheet;
    final arcane = context.tokens.arcaneText;
    final casters = sheet.spellcasting;
    String source(Spellcasting sc) => sc.name ?? spellSourceLabel(l, c, sc.classIndex);
    String speedLabel(String mode) =>
        usesMetric ? l.combatNumbersModeMeters(mode) : l.combatNumbersModeFeet(mode);
    return Column(
      key: const Key('combat-numbers'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l.combatNumbersTitle, padding: combatSectionPadding),
        NumberTileGrid(
          children: [
            NumberTile(
              key: const Key('combat-ac'),
              statKey: 'armorClass',
              icon: AppIcons.shield,
              label: l.combatNumbersArmorClass,
              value: '${sheet.armorClass}',
              breakdown: sheet.breakdown('armorClass'),
              mark: OverrideMark(character: c, field: 'armorClass'),
            ),
            NumberTile(
              key: const Key('combat-initiative'),
              statKey: 'initiative',
              icon: AppIcons.bolt,
              label: l.combatNumbersInitiative,
              value: formatModifier(sheet.initiative),
              breakdown: sheet.breakdown('initiative'),
              mark: OverrideMark(character: c, field: 'initiative'),
              corner: IconButton(
                key: const Key('roll-initiative'),
                tooltip: l.combatStatusRollInitiative,
                visualDensity: VisualDensity.compact,
                onPressed: () => rollAndShow(
                  context,
                  d20Expression(sheet.initiative),
                  label: l.combatNumbersInitiative,
                ),
                icon: AppIcon(
                  AppIcons.dice,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            NumberTile(
              key: const Key('combat-speed'),
              statKey: 'speed',
              icon: AppIcons.speed,
              label: usesMetric ? l.combatNumbersSpeedMeters : l.combatNumbersSpeedFeet,
              value: _distance(sheet.speed),
              totalText: formatFeet(sheet.speed),
              breakdown: sheet.breakdown('speed'),
              mark: OverrideMark(character: c, field: 'speed'),
            ),
            for (final MapEntry(key: mode, value: feet) in sheet.speeds.entries)
              NumberTile(
                key: Key('combat-speed-$mode'),
                statKey: 'speed.$mode',
                icon: AppIcons.speed,
                label: speedLabel(withSpeedTags(l, speedModeLabel(l, mode), sheet.speedTags[mode])),
                value: _distance(feet),
                totalText: formatFeet(feet),
                breakdown: sheet.breakdown('speed.$mode'),
              ),
            for (final sc in casters) ...[
              NumberTile(
                key: Key('combat-spell-dc-${sc.classIndex}'),
                statKey: 'spellSaveDc.${sc.classIndex}',
                icon: AppIcons.spellSaveDc,
                iconColor: arcane,
                label: casters.length > 1
                    ? l.combatNumbersSpellDcOf(source(sc))
                    : l.combatNumbersSpellDc,
                value: '${sc.saveDc}',
                breakdown: sheet.breakdown('spellSaveDc.${sc.classIndex}'),
              ),
              NumberTile(
                key: Key('combat-spell-attack-${sc.classIndex}'),
                statKey: 'spellAttackBonus.${sc.classIndex}',
                icon: AppIcons.spellAttack,
                iconColor: arcane,
                label: casters.length > 1
                    ? l.combatNumbersSpellAttackOf(source(sc))
                    : l.combatNumbersSpellAttack,
                value: formatModifier(sc.attackBonus),
                breakdown: sheet.breakdown('spellAttackBonus.${sc.classIndex}'),
              ),
            ],
            for (final dc in sheet.classSaveDcs)
              NumberTile(
                key: Key('class-save-dc-${dc.breakdownKey}'),
                statKey: dc.breakdownKey,
                icon: AppIcons.rune,
                label: '${dc.name} (${abilityLabel(l, dc.ability)})',
                value: '${dc.dc}',
                breakdown: sheet.breakdown(dc.breakdownKey),
              ),
            NumberTile(
              key: const Key('combat-perception'),
              statKey: 'passivePerception',
              icon: AppIcons.eye,
              label: l.combatNumbersPassivePerception,
              value: '${sheet.passivePerception}',
              breakdown: sheet.breakdown('passivePerception'),
              mark: OverrideMark(character: c, field: 'passivePerception'),
            ),
            NumberTile(
              key: const Key('combat-proficiency'),
              statKey: 'proficiencyBonus',
              icon: AppIcons.proficiency,
              label: l.combatNumbersProficiency,
              value: formatModifier(sheet.proficiencyBonus),
              breakdown: sheet.breakdown('proficiencyBonus'),
              mark: OverrideMark(character: c, field: 'proficiencyBonus'),
            ),
            CombatInspirationTile(character: c, canEdit: canEdit, isDm: isDm),
            if (sheet.attacksPerAction > 1)
              NumberTile(
                key: const Key('combat-attacks-per-action'),
                statKey: 'attacks-per-action',
                icon: AppIcons.sword,
                label: l.sheetSummaryAttacksPerAction,
                value: '${sheet.attacksPerAction}',
                lines: [?sheet.attacksPerActionSource],
              ),
            NumberTile(
              key: const Key('combat-max-hp'),
              statKey: 'hitPointsMax',
              icon: AppIcons.heart,
              label: l.combatNumbersMaxHp,
              value: '${sheet.hitPointsMax}',
              breakdown: sheet.breakdown('hitPointsMax'),
            ),
          ],
        ),
      ],
    );
  }
}
