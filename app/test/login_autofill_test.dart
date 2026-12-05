import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg/app.dart';
import 'package:opentrpg_core/core/auth/auth_repository.dart';
import 'package:opentrpg_core/core/auth/token_storage.dart';

import 'helpers/fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository,
  FakeTokenStorage storage,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        fakeServerInfoOverride,
        fakeServerConfigOverride(),
        fakeCampaignsOverride,
      ],
      child: const OpenTrpgApp(),
    ),
  );
  await tester.pumpAndSettle();
}

AutofillGroupState? _groupOf(WidgetTester tester, String key) =>
    AutofillGroup.maybeOf(tester.element(find.byKey(Key(key))));

void main() {
  testWidgets('email and password share one autofill group', (tester) async {
    final storage = FakeTokenStorage();
    await _pumpApp(tester, FakeAuthRepository(storage: storage), storage);

    final group = _groupOf(tester, 'login-email');
    expect(group, isNotNull);
    expect(_groupOf(tester, 'login-password'), same(group));
  });

  testWidgets('a successful sign-in closes the autofill context to save it', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.textInput, (
      call,
    ) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.textInput,
        null,
      ),
    );
    final storage = FakeTokenStorage();
    await _pumpApp(tester, FakeAuthRepository(storage: storage, loginUser: makeUser()), storage);

    await tester.enterText(find.byKey(const Key('login-email')), 'user@example.com');
    await tester.enterText(find.byKey(const Key('login-password')), 'change-me-123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    final finish = calls.where((c) => c.method == 'TextInput.finishAutofillContext');
    expect(finish.map((c) => c.arguments), contains(true));
  });
}
