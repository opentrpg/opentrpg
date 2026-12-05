import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/icons.dart';
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/breakdown.dart';
import 'package:opentrpg_core/core/ui/breakdown_sheet.dart';

import '../../../catalog/domain/catalog_format.dart';
import '../../../l10n/dnd5e_l10n.dart';
import '../../models.dart';
import '../sheet_tab_support.dart';

class CombatSpellcastingTile extends StatelessWidget {
  const CombatSpellcastingTile({
    super.key,
    required this.sheet,
    required this.spellcasting,
    required this.source,
  });

  final CharacterSheet sheet;
  final Spellcasting spellcasting;
  final String source;

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final sc = spellcasting;
    final id = 'spellcasting-${sc.classIndex}';
    final heading = l.combatNumbersSpellcasting(source, abilityLabel(l, sc.ability));
    Widget row({
      required String key,
      required AppIcons icon,
      required String label,
      required String value,
      required String note,
      required String breakdownKey,
    }) {
      void open() => showBreakdownSheet(
        context,
        title: label,
        subtitle: heading,
        icon: icon,
        iconColor: tokens.arcaneText,
        breakdown: sheet.breakdown(breakdownKey) ?? const ValueBreakdown(),
        totalText: value,
        note: note,
      );
      return InkWell(
        key: Key('$id-$key'),
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              AppIcon(icon, size: 20, color: tokens.arcaneText),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              const SizedBox(width: 8),
              Text(
                value,
                style: sheetNumeric(theme.textTheme.titleLarge)
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              IconButton(
                key: Key('$id-$key-info'),
                tooltip: l.abilitiesBreakdownOf(label),
                onPressed: open,
                icon: Icon(Icons.info_outline, size: 20, color: tokens.boneMuted),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(AppIcons.spellbook, size: 18, color: tokens.arcaneText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          row(
            key: 'save',
            icon: AppIcons.spellSaveDc,
            label: l.combatNumbersSpellSave,
            value: l.combatNumbersSpellSaveDc(sc.saveDc),
            note: l.combatNumbersSpellSaveNote,
            breakdownKey: 'spellSaveDc.${sc.classIndex}',
          ),
          const Divider(height: 1),
          row(
            key: 'attack',
            icon: AppIcons.spellAttack,
            label: l.combatNumbersSpellAttack,
            value: formatModifier(sc.attackBonus),
            note: l.combatNumbersSpellAttackNote,
            breakdownKey: 'spellAttackBonus.${sc.classIndex}',
          ),
        ],
      ),
    );
  }
}
