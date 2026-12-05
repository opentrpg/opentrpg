import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dnd5e_l10n.dart';
import '../models.dart';
import 'character_features.dart';
import 'class_features.dart';
import 'feats_section.dart';
import 'features_sheet_sections.dart';
import 'invalid_choices_notice.dart';
import 'level_up/character_choices_section.dart';
import 'sheet_tab_support.dart';

class TraitsTab extends ConsumerWidget {
  const TraitsTab({super.key, required this.character, this.canEdit = false, this.isDm = false});

  final CharacterDetail character;
  final bool canEdit;
  final bool isDm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = character;
    final noOrigin = c.classes.isEmpty && c.raceIndex == null;
    return SheetTabList(
      children: [
        InvalidChoicesNotice(character: c),
        if (noOrigin) Text(context.l5e.sheetTraitsEmpty),
        ...featuresBodySections(context, c),
        if (!noOrigin) ...[
          if (c.choices.isNotEmpty) CharacterChoicesSection(character: c),
          if (c.features.isNotEmpty)
            CharacterFeatures(character: c)
          else
            for (final cls in c.classes) ClassFeatures(characterClass: cls),
          if (c.raceIndex != null)
            RaceTraits(raceIndex: c.raceIndex!, subraceIndex: c.subraceIndex),
          FeatsSection(character: c),
        ],
        ...featuresGearSections(context, c, canEdit: canEdit, isDm: isDm),
      ],
    );
  }
}
