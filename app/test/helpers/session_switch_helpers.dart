import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/app/open_trpg_app.dart';
import 'package:opentrpg_core/core/app/session_scope.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_repository.dart';
import 'package:opentrpg_core/core/auth/token_storage.dart';
import 'package:opentrpg_core/core/auth/user_dto.dart';
import 'package:opentrpg_core/core/files/file_disk_cache.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/desktop/data/desktop_workspace.dart';
import 'package:opentrpg_dnd5e/l10n/dnd5e_localizations.dart';

import 'app_pump_fakes.dart';
import 'fake_realtime_hub.dart';
import 'fakes.dart';
import 'motion.dart';
import 'offline_helpers.dart';

final userA = makeUser(id: 'user-a', email: 'a@example.com', displayName: 'Ana Ejemplo');
final userB = makeUser(id: 'user-b', email: 'b@example.com', displayName: 'Bruno Ejemplo');

class PerUserCampaigns extends FakeCampaignsRepository {
  PerUserCampaigns(this.currentUser);

  final String? Function() currentUser;
  final Map<String, List<CampaignDetail>> byUser = {};
  int listCalls = 0;

  @override
  Future<List<CampaignSummary>> list() {
    listCalls++;
    campaigns
      ..clear()
      ..addAll(byUser[currentUser()] ?? const []);
    return super.list();
  }
}

class SessionSwitchApp {
  SessionSwitchApp(this.auth, this.campaigns);

  final FakeAuthRepository auth;
  final PerUserCampaigns campaigns;
}

Future<SessionSwitchApp> pumpSessionSwitchApp(WidgetTester tester, {bool desktop = false}) async {
  tester.view.physicalSize = desktop ? const Size(1400, 900) : const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final storage = FakeTokenStorage();
  final auth = FakeAuthRepository(storage: storage);
  final campaigns = PerUserCampaigns(() => auth.loginUser?.id)
    ..byUser[userA.id] = [makeCampaign(id: 'ca', name: 'Ruinas de Ana')]
    ..byUser[userB.id] = [makeCampaign(id: 'cb', name: 'Torre de Bruno')];
  await tester.pumpWidget(
    SessionScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(auth),
        fakeServerConfigOverride(),
        fakeServerInfoOverride,
        ...AppFakes(campaigns: campaigns).overrides,
        fakeRealtimeOverride(),
        reducedMotionOverride,
        fileDiskCacheProvider.overrideWithValue(FakeDiskCache()),
        if (desktop) desktopUiProvider.overrideWithValue(true),
      ],
      child: const OpenTrpgApp(localizationsDelegates: [Dnd5eLocalizations.delegate]),
    ),
  );
  await tester.pumpAndSettle();
  return SessionSwitchApp(auth, campaigns);
}

Future<void> signInAs(WidgetTester tester, SessionSwitchApp app, UserDto user) async {
  app.auth.loginUser = user;
  await tester.enterText(find.byKey(const Key('login-email')), user.email);
  await tester.enterText(find.byKey(const Key('login-password')), 'change-me-123');
  await tester.tap(find.text('Sign in'));
}

Future<void> signOut(WidgetTester tester) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(OpenTrpgApp)));
  await container.read(authControllerProvider.notifier).logout();
  await tester.pumpAndSettle();
}

Future<void> expectNeverShown(WidgetTester tester, String text, {int frames = 30}) async {
  for (var i = 0; i < frames; i++) {
    expect(find.text(text), findsNothing, reason: 'frame $i');
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
  expect(find.text(text), findsNothing);
}
