import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opentrpg_core/core/theme/components.dart' show SectionHeader;
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/stat_value.dart';

import '../../catalog/data/catalog_providers.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../models.dart';
import 'ability_block.dart';
import 'proficiencies_section.dart';
import 'roll_row.dart';
import 'sheet_tab_support.dart';

class AbilitiesTab extends ConsumerWidget {
  const AbilitiesTab({super.key, required this.character});

  final CharacterDetail character;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l5e;
    final skills = ref.watch(skillsProvider).value?.values ?? const [];
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: context.tokens.boneMuted);
    final sheet = character.sheet;
    final passives = [
      ('passiveInvestigation', l.sheetSkillsInvestigation, sheet.passiveInvestigation),
      ('passiveInsight', l.sheetSkillsInsight, sheet.passiveInsight),
    ];
    Widget legend(RollProficiency p, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProficiencyDot(p),
        const SizedBox(width: 6),
        Text(text, style: muted),
      ],
    );
    return SheetTabList(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${l.abilitiesHint} · '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.info_outline, size: 14, color: context.tokens.boneMuted),
                ),
                TextSpan(text: ' ${l.abilitiesHintBreakdown}'),
              ],
            ),
            key: const Key('abilities-hint'),
            style: muted,
          ),
        ),
        for (final key in abilityKeys)
          AbilityBlock(character: character, abilityKey: key, skills: skills),
        SectionHeader.flush(l.sheetSkillsPassives),
        Wrap(
          key: const Key('passives'),
          spacing: 16,
          runSpacing: 4,
          children: [
            for (final (key, label, value) in passives)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$label ', style: theme.textTheme.bodyMedium),
                  StatValue(
                    statKey: key,
                    textKey: Key('passive-$key'),
                    title: l.sheetSkillsPassiveTitle(label),
                    text: '$value',
                    breakdown: sheet.breakdown(key),
                    style: sheetNumeric(theme.textTheme.bodyLarge),
                  ),
                ],
              ),
          ],
        ),
        if (character.proficiencies.any(
          (p) => p.type != ProficiencyType.skill && p.type != ProficiencyType.savingThrow,
        ))
          ProficienciesSection(character: character),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Wrap(
            key: const Key('abilities-legend'),
            spacing: 16,
            runSpacing: 6,
            children: [
              legend(RollProficiency.proficient, l.sheetProficient),
              legend(RollProficiency.expertise, l.sheetExpertise),
              legend(RollProficiency.none, l.sheetNotProficient),
            ],
          ),
        ),
      ],
    );
  }
}
