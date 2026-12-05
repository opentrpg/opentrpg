import 'package:material_ui/material_ui.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../models.dart';
import 'combat_defenses.dart';
import 'combat_group.dart';
import 'combat_numbers.dart';
import 'counters_group.dart';
import 'vitals_section.dart' show ConditionsPanel;

class CombatStatusSection extends StatelessWidget {
  const CombatStatusSection({
    super.key,
    required this.character,
    required this.canEdit,
    this.isDm = false,
    this.conditions = true,
  });

  final CharacterDetail character;
  final bool canEdit;

  final bool isDm;

  final bool conditions;

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (conditions)
          CombatGroup(
            key: const Key('combat-conditions'),
            title: l.combatStatusConditions,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: ConditionsPanel(character: character, canEdit: canEdit),
              ),
            ],
          ),
        CountersGroup(character: character, canEdit: canEdit),
        CombatNumbersGroup(character: character, canEdit: canEdit, isDm: isDm),
        CombatDefensesGroup(sheet: character.sheet),
      ],
    );
  }
}
