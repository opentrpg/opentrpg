import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/ui/stat_tiles.dart';

void main() {
  test('columns: at least 3 and balanced rows', () {
    expect(StatTileGrid.columnsFor(6, 368), 3);
    expect(StatTileGrid.columnsFor(6, 568), 3); // room for 4: 3 + 3, never 4 + 2
    expect(StatTileGrid.columnsFor(6, 867), 6);
    expect(StatTileGrid.columnsFor(7, 867), 4);
    expect(StatTileGrid.columnsFor(3, 1368), 3);
    expect(StatTileGrid.columnsFor(12, 1368), 6);
  });

  test('a short last row is split: 9 as 5 + 4 or 3 × 3, never 6 + 3', () {
    expect(StatTileGrid.columnsFor(9, 368), 3); // the phone: 3 × 3
    expect(StatTileGrid.columnsFor(9, 568), 3); // room for 4: 3 × 3, never 4 + 4 + 1
    expect(StatTileGrid.columnsFor(9, 867), 5); // room for 6: 5 + 4
    expect(StatTileGrid.columnsFor(9, 1368), 5);
    expect(StatTileGrid.columnsFor(8, 867), 4); // 4 + 4, never 6 + 2
    expect(StatTileGrid.columnsFor(11, 867), 6); // 6 + 5
    expect(StatTileGrid.columnsFor(10, 368), 2);
    expect(StatTileGrid.columnsFor(7, 568), 4); // 4 + 3
    for (final width in [368.0, 568.0, 867.0, 1368.0]) {
      for (final count in [3, 6, 8, 9, 10, 12]) {
        final columns = StatTileGrid.columnsFor(count, width);
        expect(StatTileGrid.strandsShortRow(count, columns), isFalse, reason: '$count in $width');
      }
    }
  });
}
