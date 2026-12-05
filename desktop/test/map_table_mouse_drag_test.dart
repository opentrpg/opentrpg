import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/ui/app_scroll_behavior.dart';
import 'package:opentrpg_core/features/maps/data/fog.dart';

import 'map_table_combat_fixtures.dart';
import 'map_table_helpers.dart';

const _behavior = AppScrollBehavior();

Future<void> _mouseDrag(WidgetTester tester, Offset from, Offset by) async {
  final gesture = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
  for (var i = 1; i <= 10; i++) {
    await gesture.moveTo(from + by * (i / 10));
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

Offset _at(WidgetTester tester, double x, double y) {
  final canvas = tester.getRect(find.byKey(const Key('map-canvas')));
  return Offset(canvas.left + canvas.width * x, canvas.top + canvas.height * y);
}

void main() {
  group('mouse drags on the map table with drag scrolling on', () {
    testWidgets('a pin is dragged and saved', (tester) async {
      final maps = tableMaps();
      await pumpTable(tester, maps: maps, scrollBehavior: _behavior);
      await _mouseDrag(
        tester,
        tester.getCenter(find.byKey(const Key('map-pin-p1'))),
        const Offset(120, 0),
      );
      expect(maps.movedPins.single.pinId, 'p1');
      expect(maps.movedPins.single.x, greaterThan(0.25));
    });

    testWidgets('the map pans', (tester) async {
      await pumpTable(tester, scrollBehavior: _behavior);
      final viewer = find.byKey(const Key('map-workbench-viewer'));
      tester.widget<InteractiveViewer>(viewer).transformationController!.value =
          Matrix4.diagonal3Values(2, 2, 1);
      await tester.pumpAndSettle();
      final before = tester.getRect(find.byKey(const Key('map-canvas')));
      await _mouseDrag(
        tester,
        tester.getCenter(viewer) + const Offset(0, -150),
        const Offset(-80, -60),
      );
      expect(tester.getRect(find.byKey(const Key('map-canvas'))), isNot(before));
    });

    testWidgets('Reveal drags a fog rectangle', (tester) async {
      final maps = tableMaps();
      await pumpTable(tester, maps: maps, scrollBehavior: _behavior);
      await pressKey(tester, LogicalKeyboardKey.keyR);
      await _mouseDrag(
        tester,
        _at(tester, 0.25, 0.25),
        _at(tester, 0.75, 0.75) - _at(tester, 0.25, 0.25),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(FogMask.tryDecode(maps.fogPuts.single.png)!.at(100, 50), FogMask.revealed);
    });

    testWidgets('a tool window moves by its header', (tester) async {
      await pumpCombatTable(tester, encounter: fightRepository(), scrollBehavior: _behavior);
      final before = tester.getRect(find.byKey(const Key('encounter-panel')));
      await _mouseDrag(
        tester,
        tester.getCenter(find.text('Initiative').first),
        const Offset(200, 40),
      );
      expect(tester.getRect(find.byKey(const Key('encounter-panel'))).left, before.left + 200);
    });
  });
}
