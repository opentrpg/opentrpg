import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_repository.dart';
import 'package:opentrpg_core/core/auth/token_storage.dart';
import 'package:opentrpg_core/core/cache/response_cache.dart';
import 'package:opentrpg_core/core/files/file_disk_cache.dart';
import 'package:opentrpg_core/core/network/api_client.dart';
import 'package:opentrpg_core/features/campaigns/data/campaigns_repository.dart';

import 'helpers/fakes.dart';
import 'helpers/offline_helpers.dart';
import 'helpers/session_switch_helpers.dart';

class _UnclearableCache extends InMemoryResponseCache {
  @override
  Future<void> clear() async => throw StateError('locked');
}

void main() {
  test('the offline fallback only serves the cache of the signed-in user', () async {
    final storage = FakeTokenStorage();
    final auth = FakeAuthRepository(storage: storage);
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(auth),
        fakeServerConfigOverride(),
        responseCacheProvider.overrideWithValue(_UnclearableCache()),
        fileDiskCacheProvider.overrideWithValue(FakeDiskCache()),
      ],
    );
    addTearDown(container.dispose);
    container.read(authControllerProvider);
    await offlineSettle();
    final adapter = ScriptedAdapter()..body = [offlineCampaignJson(name: 'Ruinas de Ana')];
    final client = container.read(apiClientProvider)..dio.httpClientAdapter = adapter;
    final repository = CampaignsRepository(client);
    final session = container.read(authControllerProvider.notifier);
    Future<void> signIn(String email) => session.login(email, 'change-me-123');

    auth.loginUser = userA;
    await signIn(userA.email);
    expect((await repository.list()).single.name, 'Ruinas de Ana');
    await session.logout();

    auth.loginUser = userB;
    await signIn(userB.email);
    adapter.offline = true;
    await expectLater(repository.list(), throwsA(isA<DioException>()));
    await session.logout();

    auth.loginUser = userA;
    await signIn(userA.email);
    expect((await repository.list()).single.name, 'Ruinas de Ana');
  });
}
