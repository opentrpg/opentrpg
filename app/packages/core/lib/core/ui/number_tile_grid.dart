import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/styled_card.dart';

class NumberTileGrid extends StatelessWidget {
  const NumberTileGrid({super.key, required this.children});

  final List<Widget> children;

  static const minTileWidth = 112.0;

  static const maxColumns = 6;

  static int columnsFor(double width) =>
      (width / minTileWidth).floor().clamp(3, maxColumns).toInt();

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return StyledCard(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = math.min(
            columnsFor(constraints.maxWidth),
            children.where((c) => c is! NumberTileSpan).length.clamp(1, maxColumns).toInt(),
          );
          final rows = <Widget>[];
          var run = <Widget>[];
          void flush() {
            for (var i = 0; i < run.length; i += columns) {
              rows.add(_row(run.sublist(i, math.min(i + columns, run.length)), columns));
            }
            run = [];
          }

          for (final child in children) {
            if (child is NumberTileSpan) {
              flush();
              rows.add(child);
            } else {
              run.add(child);
            }
          }
          flush();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var r = 0; r < rows.length; r++) ...[
                if (r > 0) const Divider(height: 1),
                rows[r],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _row(List<Widget> cells, int columns) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const VerticalDivider(width: 1),
          Expanded(child: c < cells.length ? cells[c] : const SizedBox.shrink()),
        ],
      ],
    ),
  );
}

class NumberTileSpan extends StatelessWidget {
  const NumberTileSpan({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
