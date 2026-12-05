import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../alerts/session_alerts.dart';
import '../projector/table_projector.dart';
import 'app_visibility.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_state.dart';
import '../auth/session_end.dart';
import '../cache/stale_data.dart';
import '../network/connectivity.dart';
import 'background_connection.dart';
import '../../features/campaigns/data/campaigns_controller.dart';
import 'campaign_refresher.dart';
import 'live_connection.dart';
import 'realtime_events.dart';
import 'realtime_hub.dart';
import 'realtime_hub_provider.dart';
import 'realtime_link.dart';
import 'realtime_state.dart';

export 'app_visibility.dart';
export 'background_connection.dart';
export 'live_connection.dart';
export 'realtime_hub_provider.dart';
export 'realtime_state.dart';

class CampaignRealtime extends Notifier<RealtimeState> {
  CampaignRealtime(this.campaignId);

  final String campaignId;

  RealtimeLink? _link;
  bool _mapsStale = false;
  bool _joined = false;
  bool _missedBeforeJoin = false;

  CampaignRefresher get _refresher => CampaignRefresher(ref, campaignId);

  static const retryDelays = realtimeRetryDelays;

  @override
  RealtimeState build() {
    final hasNetwork = ref.watch(connectivityProvider.select((s) => s.hasNetwork));
    final signedIn = ref.watch(authControllerProvider.select((s) => s is AuthSignedIn));
    final suspended = ref.watch(realtimeSuspendedProvider);
    final ended = ref.watch(sessionEndedProvider);
    ref.read(liveConnectionProvider);
    _link = null;
    if (!hasNetwork || !signedIn || suspended || ended) {
      if (!_joined) _missedBeforeJoin = true;
      return const RealtimeState(status: RealtimeStatus.offline);
    }

    final link = RealtimeLink(ref.watch(realtimeHubProvider));
    _link = link;
    final events = link.hub.events.listen((event) => _onEvent(link, event));
    final statuses = link.hub.statusChanges.listen((status) => _onStatus(link, status));
    final refusals = link.hub.rejections.listen((id) {
      if (id == campaignId) _refused(link);
    });
    final lifecycle = AppLifecycleListener(onShow: _refreshStaleMaps, onResume: _refreshStaleMaps);
    ref.onDispose(() {
      lifecycle.dispose();
      link.alive = false;
      link.retry?.cancel();
      unawaited(events.cancel());
      unawaited(statuses.cancel());
      unawaited(refusals.cancel());
      unawaited(link.hub.leave(campaignId));
    });
    ref.listen(
      connectivityProvider.select((s) => s.networkGeneration),
      (_, _) => unawaited(_restart(link)),
    );
    unawaited(_connect(link));
    return const RealtimeState(status: RealtimeStatus.connecting);
  }

  Future<void> _restart(RealtimeLink link) async {
    if (!link.alive) return;
    link.retry?.cancel();
    link.retry = null;
    link.attempt = 0;
    state = state.copyWith(status: RealtimeStatus.connecting, nextRetryAt: () => null);
    try {
      await link.hub.restart();
    } catch (_) {
      _failed(link);
      return;
    }
    _adopt(link);
  }

  Future<void> retryNow() async {
    final link = _link;
    if (link == null || !link.alive || state.status == RealtimeStatus.connected) return;
    link.retry?.cancel();
    link.retry = null;
    link.attempt = 0;
    link.refused = false;
    state = state.copyWith(status: RealtimeStatus.connecting, nextRetryAt: () => null);
    await _connect(link);
  }

  Future<void> _connect(RealtimeLink link) async {
    try {
      await link.hub.connect(campaignId);
    } catch (_) {
      _failed(link);
      return;
    }
    _adopt(link);
  }

  void _failed(RealtimeLink link) {
    if (!link.alive || link.refused) return;
    _missedBeforeJoin = true;
    if (link.hub.status == RealtimeStatus.connected) return _adopt(link);
    state = state.copyWith(status: RealtimeStatus.disconnected);
    _scheduleRetry(link);
  }

  void _adopt(RealtimeLink link) {
    final live = link.hub.status;
    if (live != state.status) _onStatus(link, live);
  }

  void _refused(RealtimeLink link) {
    if (!link.alive) return;
    link.refused = true;
    link.retry?.cancel();
    link.retry = null;
    state = state.copyWith(status: RealtimeStatus.disconnected, nextRetryAt: () => null);
    ref.invalidate(campaignsControllerProvider);
  }

  void _scheduleRetry(RealtimeLink link) {
    if (!link.alive || link.refused || (link.retry?.isActive ?? false)) return;
    final delay = retryDelays[link.attempt.clamp(0, retryDelays.length - 1)];
    link.attempt++;
    state = state.copyWith(nextRetryAt: () => DateTime.now().add(delay));
    link.retry = Timer(delay, () {
      link.retry = null;
      if (!link.alive) return;
      state = state.copyWith(status: RealtimeStatus.connecting, nextRetryAt: () => null);
      unawaited(_connect(link));
    });
  }

  void _onStatus(RealtimeLink link, RealtimeStatus status) {
    if (!link.alive || !link.hub.campaignIds.contains(campaignId)) return;
    var next = state.copyWith(status: status);
    switch (status) {
      case RealtimeStatus.connected:
        link.retry?.cancel();
        link.retry = null;
        link.attempt = 0;
        ref.read(connectivityProvider.notifier).reportRequestSucceeded();
        if (_joined) ref.read(sessionAlertsProvider).catchUp();
        if ((!_joined && _missedBeforeJoin) || _servedFromCache()) _refresher.refreshAll();
        _joined = true;
        next = next.copyWith(nextRetryAt: () => null, lastConnectedAt: DateTime.now());
      case RealtimeStatus.disconnected:
        _missedBeforeJoin = !_joined;
        state = next;
        _scheduleRetry(link);
        return;
      case RealtimeStatus.offline || RealtimeStatus.connecting || RealtimeStatus.reconnecting:
        break;
    }
    state = next;
  }

  bool _servedFromCache() => ref
      .read(staleDataProvider)
      .keys
      .any((key) => '${key.split('?').first}/'.contains('/campaigns/$campaignId/'));

  void _onEvent(RealtimeLink link, CampaignEvent event) {
    if (!link.alive) return;
    if (!event.isFor(campaignId)) return refreshUserScope(ref, event);
    if ((event is MapUpdated || event is MapFogUpdated) && _mapsWait()) {
      _mapsStale = true;
      return;
    }
    _refresher.handle(event);
  }

  bool _mapsWait() {
    if (ref.read(appVisibleProvider)()) return false;
    final table = ref.read(tableProjectorProvider);
    return !table.open || table.live == null;
  }

  void _refreshStaleMaps() {
    if (!_mapsStale) return;
    _mapsStale = false;
    _refresher.refreshMaps();
  }
}

final campaignRealtimeProvider = NotifierProvider.autoDispose
    .family<CampaignRealtime, RealtimeState, String>(CampaignRealtime.new);
