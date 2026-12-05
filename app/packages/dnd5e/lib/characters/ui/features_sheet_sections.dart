import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/theme/components.dart' show SectionHeader;

import '../../catalog/data/models.dart' show ItemModifier;
import '../../catalog/domain/item_modifier_format.dart';
import '../../catalog/ui/detail_widgets.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../character_header.dart' show sizeSourceLabel;
import '../domain/character_format.dart';
import '../domain/height_weight.dart' show formatHeightAndWeight;
import '../models.dart';
import 'breath_weapon_card.dart';
import 'combat/companion_section.dart';
import 'entity/entity_section.dart';
import 'item_enhancements_section.dart';
import 'senses_section.dart';

List<Widget> featuresBodySections(BuildContext context, CharacterDetail c) {
  final l = context.l5e;
  final sheet = c.sheet;
  return [
    FactRow(
      l.sheetSummaryHeightWeight,
      formatHeightAndWeight(c.heightInches, c.weightPounds),
      key: const Key('features-height-weight'),
    ),
    if (sheet.size.isNotEmpty)
      FactRow(
        l.sheetSummarySize,
        [
          sizeLabel(sheet.size),
          if (sheet.sizeSource case final source?) sizeSourceLabel(c, source),
        ].join(' · '),
        key: const Key('features-size'),
      ),
    SensesSection(sheet: sheet),
  ];
}

List<Widget> featuresGearSections(
  BuildContext context,
  CharacterDetail c, {
  required bool canEdit,
  required bool isDm,
}) {
  final l = context.l5e;
  final sheet = c.sheet;
  return [
    if (sheet.breathWeapon != null) BreathWeaponCard(character: c),
    if (c.companion != null || c.companionFeature != null) ...[
      SectionHeader.flush(l.sheetSummaryCompanion),
      CompanionSection(character: c, canEdit: canEdit, isDm: isDm),
    ],
    if (EntitySection.shows(c) || canEdit)
      EntitySectionBlock(character: c, canEdit: canEdit, isDm: isDm, title: l.entitySectionTitle),
    if (ItemEnhancementsSection.shows(c)) ItemEnhancementsSection(character: c, canEdit: canEdit),
    if (sheet.itemEffects.isNotEmpty) ...[
      SectionHeader.flush(l.sheetSummaryItemEffects),
      for (final (i, effect) in sheet.itemEffects.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${effect.itemName}: ${describeItemModifier(l, ItemModifier(kind: effect.kind, target: effect.target, value: effect.value))}',
            key: Key('item-effect-$i'),
          ),
        ),
    ],
  ];
}
