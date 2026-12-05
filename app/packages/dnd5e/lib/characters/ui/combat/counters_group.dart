import 'package:material_ui/material_ui.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../models.dart';
import 'combat_rows.dart';
import 'counter_row.dart';

class CountersGroup extends StatelessWidget {
  const CountersGroup({super.key, required this.character, required this.canEdit});

  final CharacterDetail character;
  final bool canEdit;

  @override
  Widget build(BuildContext context) => CombatGroup(
    key: const Key('combat-counters'),
    title: context.l5e.countersTitle,
    children: [
      for (final counter in character.combat.counters)
        CounterRow(
          key: Key('counter-${counter.key}'),
          character: character,
          counter: counter,
          canEdit: canEdit,
        ),
    ],
  );
}
