import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opentrpg_core/core/theme/icons.dart';
import 'package:opentrpg_core/core/theme/reserved_gold.dart';
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/app_message.dart';
import 'package:opentrpg_core/core/ui/number_tiles.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../dnd5e_characters_controller.dart';
import '../../models.dart';
import 'combat_support.dart';

class CombatInspirationTile extends ConsumerWidget {
  const CombatInspirationTile({
    super.key,
    required this.character,
    required this.canEdit,
    required this.isDm,
  });

  final CharacterDetail character;
  final bool canEdit;
  final bool isDm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l5e;
    final c = character;
    final points = c.inspirationPoints;
    void change(int n) => runCombat(
      context,
      () => ref
          .read(dnd5eCharacterControllerProvider(c.id).notifier)
          .patchCombat(CombatPatch(inspirationPoints: n)),
    );
    final spend = canEdit && points > 0;
    return ReservedGold(
      key: const Key('inspiration'),
      reason: GoldReason.turn,
      child: NumberTile(
        key: const Key('combat-inspiration'),
        statKey: 'inspiration',
        icon: AppIcons.inspiration,
        iconColor: points > 0 ? context.tokens.oldGoldText : null,
        label: l.combatNumbersInspiration,
        value: points > 0 ? '$points' : '—',
        valueKey: const Key('inspiration-value'),
        valueColor: points > 0 ? context.tokens.oldGoldText : null,
        footer: !spend && !isDm
            ? null
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDm)
                    _footerButton(
                      key: const Key('inspiration-minus'),
                      tooltip: l.combatStatusInspirationRemove,
                      onPressed: points > 0 ? () => change(points - 1) : null,
                      icon: Icons.remove,
                    ),
                  if (spend)
                    _footerButton(
                      key: const Key('inspiration-spend'),
                      tooltip: l.combatStatusInspirationSpend,
                      onPressed: () {
                        change(points - 1);
                        showAppMessage(
                          context,
                          l.combatStatusInspirationSpent,
                          key: const Key('inspiration-spent'),
                        );
                      },
                      icon: Icons.star_half,
                    ),
                  if (isDm)
                    _footerButton(
                      key: const Key('inspiration-plus'),
                      tooltip: l.combatStatusInspirationGive,
                      onPressed: points < c.inspirationMax ? () => change(points + 1) : null,
                      icon: Icons.add,
                    ),
                ],
              ),
      ),
    );
  }
}

IconButton _footerButton({
  required Key key,
  required String tooltip,
  required VoidCallback? onPressed,
  required IconData icon,
}) => IconButton(
  key: key,
  tooltip: tooltip,
  onPressed: onPressed,
  padding: EdgeInsets.zero,
  style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
  constraints: const BoxConstraints.tightFor(width: 36, height: 44),
  icon: Icon(icon, size: 20),
);
