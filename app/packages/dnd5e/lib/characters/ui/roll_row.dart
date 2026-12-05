import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/theme/app_icon.dart';
import 'package:opentrpg_core/core/theme/icons.dart';
import 'package:opentrpg_core/core/theme/tokens.dart';
import 'package:opentrpg_core/core/ui/breakdown.dart';
import 'package:opentrpg_core/core/ui/breakdown_sheet.dart';
import 'package:opentrpg_core/features/dice/domain/dice_expression.dart';
import 'package:opentrpg_core/features/dice/ui/dice_sheet.dart';

import '../../dice/d20_rolls.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../models.dart';
import 'override_mark.dart';
import 'sheet_tab_support.dart';
import 'skill_rolls.dart' show pickAdvantageMode;

enum RollProficiency { none, proficient, expertise }

class ProficiencyDot extends StatelessWidget {
  const ProficiencyDot(this.proficiency, {super.key});

  final RollProficiency proficiency;

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    final accent = Theme.of(context).colorScheme.primary;
    final edge = context.tokens.edge;
    final ring = BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: proficiency == RollProficiency.none ? edge : accent, width: 1.5),
    );
    return Semantics(
      label: switch (proficiency) {
        RollProficiency.none => l.sheetNotProficient,
        RollProficiency.proficient => l.sheetProficient,
        RollProficiency.expertise => l.sheetExpertise,
      },
      child: SizedBox.square(
        dimension: 14,
        child: switch (proficiency) {
          RollProficiency.none => DecoratedBox(decoration: ring),
          RollProficiency.proficient => DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          ),
          RollProficiency.expertise => DecoratedBox(
            decoration: ring,
            child: Padding(
              padding: const EdgeInsets.all(2.5),
              child: DecoratedBox(decoration: ring),
            ),
          ),
        },
      ),
    );
  }
}

class RollRow extends StatelessWidget {
  const RollRow({
    super.key,
    required this.id,
    required this.character,
    required this.label,
    required this.rollLabel,
    required this.value,
    required this.proficiency,
    this.breakdown,
    this.statKey,
  });

  final String id;
  final CharacterDetail character;
  final String label;
  final String rollLabel;
  final int value;
  final RollProficiency proficiency;
  final ValueBreakdown? breakdown;
  final String? statKey;

  Future<void> _roll(BuildContext context, [AdvantageMode mode = AdvantageMode.normal]) =>
      rollAndShow(context, d20Expression(value, mode: mode), label: rollLabel);

  Future<void> _rollWithMode(BuildContext context) async {
    final mode = await pickAdvantageMode(context, rollLabel);
    if (mode == null || !context.mounted) return;
    await _roll(context, mode);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    final theme = Theme.of(context);
    final modifier = formatModifier(value);
    final field = statKey;
    final marked = breakdown?.hasItemOrOverride ?? false;
    return InkWell(
      key: Key(id),
      onTap: () => _roll(context),
      onLongPress: () => _rollWithMode(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            children: [
              ProficiencyDot(proficiency, key: Key('$id-${proficiency.name}')),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Text(
                modifier,
                key: Key('$id-value'),
                style: sheetNumeric(theme.textTheme.titleMedium),
              ),
              if (marked)
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 10),
                  child: DecoratedBox(
                    key: Key('stat-mark-${field ?? id}'),
                    decoration: BoxDecoration(color: context.tokens.ember, shape: BoxShape.circle),
                    child: const SizedBox.square(dimension: 6),
                  ),
                ),
              if (field != null) OverrideMark(character: character, field: field),
              IconButton(
                key: Key('$id-info'),
                tooltip: l.abilitiesBreakdownOf(rollLabel),
                visualDensity: VisualDensity.compact,
                onPressed: () => showBreakdownSheet(
                  context,
                  title: rollLabel,
                  breakdown: breakdown ?? const ValueBreakdown(),
                  totalText: modifier,
                ),
                icon: Icon(Icons.info_outline, size: 20, color: context.tokens.boneMuted),
              ),
              AppIcon(AppIcons.dice, size: 18, color: theme.colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
