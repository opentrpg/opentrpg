import 'package:opentrpg_core/core/theme/icons.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../models.dart';
import 'resources_section.dart';

enum CombatSection {
  actions,
  spells,
  status,
  more;

  String labelOf(Dnd5eLocalizations l) => switch (this) {
    actions => l.combatSectionActions,
    spells => l.combatSectionSpells,
    status => l.combatSectionStatus,
    more => l.combatSectionMore,
  };

  AppIcons get icon => switch (this) {
    actions => AppIcons.sword,
    spells => AppIcons.spellbook,
    status => AppIcons.heart,
    more => AppIcons.rune,
  };
}

String combatSectionPreference(String characterId) => 'character.$characterId.combatSection';

List<CombatSection> combatSectionsOf(CharacterDetail character) => [
  CombatSection.actions,
  if (character.spells.isNotEmpty ||
      regularSlots(character).isNotEmpty ||
      pactSlotsOf(character) != null)
    CombatSection.spells,
  CombatSection.status,
  CombatSection.more,
];

const wideCombatWidth = 840.0;

const sideColumnWidth = 400.0;

const sectionBarHeight = 48.0;
