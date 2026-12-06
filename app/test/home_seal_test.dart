import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';

import 'helpers/app_pump.dart';
import 'helpers/fake_realtime_hub.dart';

void main() {
  testWidgets('the campaigns list shows the live seal of the user connection', (tester) async {
    final hub = FakeRealtimeHub();
    await pumpRealApp(tester, location: '/', realtime: hub, size: const Size(412, 915));

    final bar = find.descendant(
      of: find.byType(AppBar),
      matching: find.byKey(const Key('realtime-status')),
    );
    expect(bar, findsOneWidget);
    expect(find.byKey(const Key('realtime-connected')), findsOneWidget);

    hub.setStatus(RealtimeStatus.reconnecting);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('realtime-reconnecting')), findsOneWidget);
  });
}
