import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opentrpg_core/features/characters/data/characters_controller.dart';

import '../../../../l10n/dnd5e_l10n.dart';
import '../../../models.dart';
import '../resource_row.dart';
import '../resources_data.dart';

CharacterResource? _resourceOf(CharacterDetail character, String key) =>
    resourcesOf(character).where((r) => r.key == key && r.max > 0).firstOrNull;

Widget? panelResourceButton(
  BuildContext context,
  CharacterDetail character,
  String key,
  Key buttonKey, {
  required bool canEdit,
  required bool isDm,
}) {
  if (_resourceOf(character, key) == null) return null;
  return IconButton(
    key: buttonKey,
    tooltip: context.l5e.panelResourceDetail,
    visualDensity: VisualDensity.compact,
    icon: const Icon(Icons.tune),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final now = ref.watch(characterControllerProvider(character.id)).value ?? character;
          final resource = _resourceOf(now, key);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: resource == null
                  ? const SizedBox.shrink()
                  : ResourceRow(
                      key: Key('resource-${resource.id}'),
                      character: now,
                      resource: resource,
                      canEdit: canEdit,
                      isDm: isDm,
                      spendable: false,
                    ),
            ),
          );
        },
      ),
    ),
  );
}
