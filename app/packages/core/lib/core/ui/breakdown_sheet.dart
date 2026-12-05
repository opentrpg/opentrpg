import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/core_l10n.dart';
import '../systems/system_registry.dart';
import '../theme/app_icon.dart';
import '../theme/big_number.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import 'breakdown.dart';
import 'breakdown_icon.dart';

export 'breakdown_icon.dart';

Future<void> showBreakdownSheet(
  BuildContext context, {
  required String title,
  required ValueBreakdown breakdown,
  String? totalText,
  List<String> lines = const [],
  AppIcons? icon,
  Color? iconColor,
  String? subtitle,
  String? note,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => BreakdownSheet(
      title: title,
      breakdown: breakdown,
      totalText: totalText,
      lines: lines,
      icon: icon,
      iconColor: iconColor,
      subtitle: subtitle,
      note: note,
    ),
  );
}

class BreakdownSheet extends StatelessWidget {
  const BreakdownSheet({
    super.key,
    required this.title,
    required this.breakdown,
    this.totalText,
    this.lines = const [],
    this.icon,
    this.iconColor,
    this.subtitle,
    this.note,
  });

  final String title;
  final ValueBreakdown breakdown;
  final String? totalText;

  final List<String> lines;
  final AppIcons? icon;
  final Color? iconColor;
  final String? subtitle;
  final String? note;

  bool get _headline => subtitle != null;

  static String partText(BreakdownPart part, {required bool first}) =>
      first && part.source == 'base' && part.value >= 0
      ? '${part.value}'
      : formatModifier(part.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final system = context
        .findAncestorWidgetOfExactType<UncontrolledProviderScope>()
        ?.container
        .read(defaultGameSystemUiProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: SingleChildScrollView(
          key: const Key('breakdown-sheet'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (icon case final icon?) ...[
                    AppIcon(icon, size: 22, color: iconColor ?? tokens.boneMuted),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      key: const Key('breakdown-title'),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              if (subtitle case final subtitle?)
                Text(
                  subtitle,
                  key: const Key('breakdown-subtitle'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: tokens.boneMuted),
                ),
              if (_headline)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    totalText ?? '${breakdown.total}',
                    key: const Key('breakdown-total'),
                    style: BigNumber.valueStyle(context, compact: true),
                  ),
                ),
              const SizedBox(height: 8),
              for (var i = 0; i < lines.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    lines[i],
                    key: Key('breakdown-line-$i'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              if (breakdown.parts.isEmpty && lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(context.l10n.breakdownEmpty, style: theme.textTheme.bodyMedium),
                ),
              for (var i = 0; i < breakdown.parts.length; i++)
                Padding(
                  key: Key('breakdown-part-$i'),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      breakdownSourceIcon(
                        breakdown.parts[i],
                        systemIcon: system?.breakdownIcon(breakdown.parts[i]),
                        color:
                            breakdown.parts[i].source == 'item' ||
                                breakdown.parts[i].source == 'override'
                            ? tokens.emberText
                            : tokens.boneMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(breakdown.parts[i].label)),
                      Text(
                        partText(breakdown.parts[i], first: i == 0),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              Divider(color: tokens.rune),
              if (!_headline)
                Row(
                  children: [
                    Expanded(
                      child: Text(context.l10n.breakdownTotal, style: theme.textTheme.titleMedium),
                    ),
                    Text(
                      totalText ?? '${breakdown.total}',
                      key: const Key('breakdown-total'),
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              if (note case final note?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    note,
                    key: const Key('breakdown-note'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: tokens.boneMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
