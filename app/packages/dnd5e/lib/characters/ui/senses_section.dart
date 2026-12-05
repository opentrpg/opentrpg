import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/ui/stat_value.dart';
import 'package:opentrpg_core/core/theme/components.dart' show SectionHeader;

import '../../catalog/ui/beast_labels.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../models.dart';
import '../../ui/measure_format.dart';

class SensesSection extends StatelessWidget {
  const SensesSection({super.key, required this.sheet});

  final CharacterSheet sheet;

  @override
  Widget build(BuildContext context) {
    final l = context.l5e;
    if (sheet.senses.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('senses'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader.flush(l.sheetSummarySenses),
        for (final e in sheet.senses.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Text(
                  '${senseLabel(l, e.key)}: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                StatValue(
                  statKey: 'sense-${e.key}',
                  text: formatFeet(e.value.value),
                  title: senseLabel(l, e.key),
                  breakdown: e.value.breakdown,
                  textKey: Key('sense-${e.key}'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
