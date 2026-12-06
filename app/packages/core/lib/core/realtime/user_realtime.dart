import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_state.dart';
import '../auth/session_end.dart';
import '../network/connectivity.dart';
import 'app_visibility.dart';
import 'background_connection.dart';
import 'campaign_refresher.dart';
import 'realtime_hub.dart';
import 'realtime_hub_provider.dart';
import 'realtime_link.dart';

class AppForeground extends Notifier<bool> {
  @override
  bool build() {
    final listener = AppLifecycleListener(
      onShow: () => state = true,
      onResume: () => state = true,
      onHide: () => state = false,
    );
    ref.onDispose(listener.dispose);
    return ref.read(appVisibleProvider)();
  }
}

final appForegroundProvider = NotifierProvider<AppForeground, bool>(AppForeground.new);

class UserRealtime extends Notifier<RealtimeStatus> {
  bool _missed = false;
  bool _connectedOnce = false;

  @override
  RealtimeStatus build() {
    final hasNetwork = ref.watch(connectivityProvider.select((s) => s.hasNetwork));
    final signedIn = ref.watch(authControllerProvider.select((s) => s is AuthSignedIn));
    final ended = ref.watch(sessionEndedProvider);
    final foreground = ref.watch(appForegroundProvider);
    final suspended = ref.watch(realtimeSuspendedProvider);
    if (!hasNetwork || !signedIn || ended || !foreground || suspended) {
      _missed = _missed || _connectedOnce;
      return RealtimeStatus.offline;
    }

    final link = RealtimeLink(ref.watch(realtimeHubProvider));
    final events = link.hub.events.listen((event) {
      if (link.alive) refreshUserScope(ref, event);
    });
    final statuses = link.hub.statusChanges.listen((status) => _onStatus(link, status));
    ref.onDispose(() {
      link.alive = false;
      link.retry?.cancel();
      unawaited(events.cancel());
      unawaited(statuses.cancel());
      unawaited(link.hub.leaveUser());
    });
    ref.listen(connectivityProvider.select((s) => s.networkGeneration), (_, _) {
      if (link.hub.campaignIds.isEmpty) unawaited(_restart(link));
    });
    unawaited(_connect(link));
    return RealtimeStatus.connecting;
  }

  Future<void> _connect(RealtimeLink link) async {
    try {
      await link.hub.connectUser();
    } catch (_) {
      return _failed(link);
    }
    _adopt(link);
  }

  Future<void> _restart(RealtimeLink link) async {
    if (!link.alive) return;
    link.retry?.cancel();
    link.retry = null;
    link.attempt = 0;
    try {
      await link.hub.restart();
    } catch (_) {
      return _failed(link);
    }
    _adopt(link);
  }

  void _failed(RealtimeLink link) {
    if (!link.alive) return;
    _missed = true;
    if (link.hub.status == RealtimeStatus.connected) return _adopt(link);
    state = RealtimeStatus.disconnected;
    _scheduleRetry(link);
  }

  void _adopt(RealtimeLink link) {
    if (link.alive && link.hub.status != state) _onStatus(link, link.hub.status);
  }

  void _scheduleRetry(RealtimeLink link) {
    if (!link.alive || (link.retry?.isActive ?? false)) return;
    final delay = realtimeRetryDelays[link.attempt.clamp(0, realtimeRetryDelays.length - 1)];
    link.attempt++;
    link.retry = Timer(delay, () {
      link.retry = null;
      if (link.alive) unawaited(_connect(link));
    });
  }

  void _onStatus(RealtimeLink link, RealtimeStatus status) {
    if (!link.alive || !link.hub.followsUser) return;
    state = status;
    switch (status) {
      case RealtimeStatus.connected:
        link.retry?.cancel();
        link.retry = null;
        link.attempt = 0;
        if (_missed) reloadUserScope(ref);
        _missed = false;
        _connectedOnce = true;
      case RealtimeStatus.disconnected || RealtimeStatus.reconnecting:
        _missed = _missed || _connectedOnce;
        if (status == RealtimeStatus.disconnected) _scheduleRetry(link);
      case RealtimeStatus.offline || RealtimeStatus.connecting:
        break;
    }
  }
}

final userRealtimeProvider = NotifierProvider<UserRealtime, RealtimeStatus>(UserRealtime.new);
