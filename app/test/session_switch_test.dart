import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_switch_helpers.dart';

void main() {
  testWidgets('another user signing in never sees the previous campaigns', (tester) async {
    final app = await pumpSessionSwitchApp(tester);
    await signInAs(tester, app, userA);
    await tester.pumpAndSettle();
    expect(find.text('Ruinas de Ana'), findsOneWidget);

    await signOut(tester);
    await signInAs(tester, app, userB);
    await expectNeverShown(tester, 'Ruinas de Ana');

    expect(find.text('Torre de Bruno'), findsOneWidget);
  });

  testWidgets('the same user signing in again fetches the campaigns again', (tester) async {
    final app = await pumpSessionSwitchApp(tester);
    await signInAs(tester, app, userA);
    await tester.pumpAndSettle();
    final calls = app.campaigns.listCalls;

    await signOut(tester);
    await signInAs(tester, app, userA);
    await tester.pumpAndSettle();

    expect(app.campaigns.listCalls, greaterThan(calls));
    expect(find.text('Ruinas de Ana'), findsOneWidget);
  });
}
