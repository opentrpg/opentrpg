import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg/app.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_state.dart';
import 'package:opentrpg_core/core/storage/local_preferences.dart';
import 'package:opentrpg_core/core/ui/app_scroll_behavior.dart';

import 'helpers/fakes.dart';
import 'helpers/session_fakes.dart';
import 'appearance_fixtures.dart';

const _desktop = TargetPlatformVariant({TargetPlatform.linux, TargetPlatform.windows});

Future<void> _mouseDrag(WidgetTester tester, Offset from, Offset by) async {
  final gesture = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
  for (var i = 1; i <= 10; i++) {
    await gesture.moveTo(from + by * (i / 10));
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

Offset _start(WidgetTester tester, String key) =>
    tester.getTopLeft(find.byKey(Key(key))) + const Offset(4, 12);

void main() {
  final list = ScrollController();
  final line = TextEditingController();
  final lines = TextEditingController();
  String? selected;
  var slider = 0.0;

  Future<void> pumpList(WidgetTester tester) async {
    line.text = List.generate(40, (i) => 'word$i').join(' ');
    lines.text = List.generate(40, (i) => 'line $i').join('\n');
    selected = null;
    slider = 0;
    await tester.pumpWidget(
      MaterialApp(
        scrollBehavior: const AppScrollBehavior(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ListView(
              controller: list,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(key: const Key('line'), controller: line),
                ),
                SizedBox(
                  height: 120,
                  child: TextField(
                    key: const Key('lines'),
                    controller: lines,
                    maxLines: null,
                    expands: true,
                  ),
                ),
                SelectionArea(
                  onSelectionChanged: (content) => selected = content?.plainText,
                  child: const Text('Words to select with the mouse', key: Key('area')),
                ),
                Slider(
                  key: const Key('slider'),
                  value: slider,
                  onChanged: (v) => setState(() => slider = v),
                ),
                for (var i = 0; i < 60; i++) SizedBox(height: 40, child: Text('row $i')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the app scrolls by dragging with the mouse', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dnd5eSystemsOverride(),
          localPreferencesProvider.overrideWithValue(await appearancePrefs()),
          fakeServerConfigOverride(),
          authControllerProvider.overrideWith(() => FixedAuthController(AuthSignedIn(makeUser()))),
          fakeCampaignsOverride,
          fakeServerInfoOverride,
          sessionsOverride(FakeSessionsRepository()),
        ],
        child: const OpenTrpgApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(const Key('home-page')));
    expect(ScrollConfiguration.of(context).dragDevices, containsAll(PointerDeviceKind.values));
  });

  testWidgets('a mouse drag scrolls a list', (tester) async {
    await pumpList(tester);
    await _mouseDrag(tester, tester.getCenter(find.text('row 5')), const Offset(0, -200));
    expect(list.offset, 200);
  }, variant: _desktop);

  testWidgets('a mouse drag in a text field selects instead of scrolling', (tester) async {
    await pumpList(tester);
    await _mouseDrag(tester, _start(tester, 'line'), const Offset(150, 0));
    expect(line.selection.isCollapsed, isFalse);
    await _mouseDrag(tester, _start(tester, 'lines'), const Offset(30, 60));
    expect(lines.selection.isCollapsed, isFalse);
    expect(list.offset, 0);
  }, variant: _desktop);

  testWidgets('a mouse drag over selectable text selects it', (tester) async {
    await pumpList(tester);
    await _mouseDrag(tester, _start(tester, 'area'), const Offset(120, 0));
    expect(selected, isNotEmpty);
    expect(list.offset, 0);
  }, variant: _desktop);

  testWidgets('a slider in a list keeps its mouse drag', (tester) async {
    await pumpList(tester);
    await _mouseDrag(
      tester,
      tester.getCenter(find.byKey(const Key('slider'))),
      const Offset(80, 4),
    );
    expect(slider, greaterThan(0.5));
    expect(list.offset, 0);
  }, variant: _desktop);
}
