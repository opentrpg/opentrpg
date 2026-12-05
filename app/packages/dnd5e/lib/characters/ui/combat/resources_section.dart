import 'package:material_ui/material_ui.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../models.dart';
import 'combat_rows.dart';
import 'resource_row.dart';
import 'resources_data.dart';

export 'combat_controller.dart';
export 'combat_item_detail.dart';
export 'consumables_section.dart';
export 'resource_row.dart';
export 'resources_data.dart';
export 'spell_slots_section.dart';
export 'wide_slot_row.dart';

class ResourceUsesSection extends StatelessWidget {
  const ResourceUsesSection({
    super.key,
    required this.character,
    required this.canEdit,
    this.isDm = false,
  });

  final CharacterDetail character;
  final bool canEdit;
  final bool isDm;

  @override
  Widget build(BuildContext context) {
    final owned = panelOwnedResources(character);
    return CombatGroup(
      key: const Key('combat-resource-uses'),
      title: context.l5e.resourcesTitle,
      children: [
        for (final resource in resourcesOf(character))
          if (resource.max > 0 && !owned.contains(resource.key))
            ResourceRow(
              key: Key('resource-${resource.id}'),
              character: character,
              resource: resource,
              canEdit: canEdit,
              isDm: isDm,
            ),
      ],
    );
  }
}
