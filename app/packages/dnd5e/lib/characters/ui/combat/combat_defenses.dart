import 'package:material_ui/material_ui.dart';

import '../../../catalog/domain/catalog_format.dart';
import '../../../l10n/dnd5e_l10n.dart';
import '../../../ui/rule_icon_widgets.dart';
import '../../domain/character_format.dart';
import '../../models.dart';
import 'combat_group.dart';

bool hasDefenses(CharacterSheet sheet) =>
    sheet.resistances.isNotEmpty ||
    sheet.immunities.isNotEmpty ||
    sheet.conditionImmunities.isNotEmpty ||
    sheet.lostSavingThrows.isNotEmpty ||
    sheet.lostSkills.isNotEmpty;

class CombatDefensesGroup extends StatelessWidget {
  const CombatDefensesGroup({super.key, required this.sheet});

  final CharacterSheet sheet;

  @override
  Widget build(BuildContext context) {
    if (!hasDefenses(sheet)) return const SizedBox.shrink();
    final l = context.l5e;
    Widget chip(String key, String text, String source, [Widget? avatar]) {
      final label = source.isEmpty ? text : '$text · $source';
      return Tooltip(
        message: label,
        child: Chip(key: Key(key), avatar: avatar, label: Text(label)),
      );
    }

    return CombatGroup(
      key: const Key('defenses'),
      title: l.sheetDefensesTitle,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final r in sheet.resistances)
                chip(
                  'resistance-${r.damageType}',
                  l.sheetDefensesResistance(damageTypeLabel(r.damageType)),
                  r.label,
                  damageTypeGlyph(r.damageType),
                ),
              for (final i in sheet.immunities)
                chip(
                  'immunity-${i.type}',
                  l.sheetDefensesImmunity(damageTypeLabel(i.type)),
                  i.label,
                  damageTypeGlyph(i.type),
                ),
              for (final i in sheet.conditionImmunities)
                chip(
                  'condition-immunity-${i.type}',
                  l.sheetDefensesConditionImmunity(conditionLabel(i.type)),
                  i.label,
                  conditionGlyph(i.type),
                ),
              for (final lost in sheet.lostSavingThrows)
                chip(
                  'lost-save-${lost.type}',
                  l.sheetDefensesLostSave(abilityLabel(l, lost.type)),
                  lost.label,
                ),
              for (final lost in sheet.lostSkills)
                chip(
                  'lost-skill-${lost.type}',
                  l.sheetDefensesLostSkill(skillLabel(l, lost.type)),
                  lost.label,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
