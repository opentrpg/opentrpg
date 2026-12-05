import 'package:material_ui/material_ui.dart';

import '../../l10n/core_l10n.dart';
import '../theme/app_icon.dart';
import '../theme/big_number.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import 'breakdown.dart';
import 'breakdown_sheet.dart';

export 'number_tile_grid.dart';

class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.statKey,
    required this.icon,
    required this.label,
    required this.value,
    this.breakdown,
    this.lines = const [],
    this.totalText,
    this.iconColor,
    this.valueColor,
    this.valueKey,
    this.mark,
    this.corner,
    this.footer,
  });

  final String statKey;
  final AppIcons icon;
  final String label;
  final String value;
  final ValueBreakdown? breakdown;
  final List<String> lines;
  final String? totalText;
  final Color? iconColor;
  final Color? valueColor;
  final Key? valueKey;
  final Widget? mark;
  final Widget? corner;
  final Widget? footer;

  ValueBreakdown? get _origin => breakdown ?? (lines.isEmpty ? null : const ValueBreakdown());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final origin = _origin;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 20, color: iconColor ?? tokens.boneMuted),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  key: valueKey,
                  style: BigNumber.valueStyle(context, compact: true).copyWith(color: valueColor),
                ),
                if (origin != null && origin.hasItemOrOverride)
                  Padding(
                    padding: const EdgeInsets.only(left: 2, top: 2),
                    child: DecoratedBox(
                      key: Key('stat-mark-$statKey'),
                      decoration: BoxDecoration(color: tokens.ember, shape: BoxShape.circle),
                      child: const SizedBox.square(dimension: 6),
                    ),
                  ),
                ?mark,
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.boneMuted),
            textAlign: TextAlign.center,
          ),
          ?footer,
        ],
      ),
    );
    final Widget body = origin == null
        ? content
        : Semantics(
            button: true,
            hint: context.l10n.statValueHint,
            child: InkWell(
              key: Key('stat-$statKey'),
              onTap: () => showBreakdownSheet(
                context,
                title: label,
                breakdown: origin,
                totalText: totalText ?? value,
                lines: lines,
              ),
              child: content,
            ),
          );
    final cornerWidget = corner;
    if (cornerWidget == null) return body;
    return Stack(
      children: [
        SizedBox(width: double.infinity, child: body),
        Positioned(top: 0, right: 0, child: cornerWidget),
      ],
    );
  }
}
