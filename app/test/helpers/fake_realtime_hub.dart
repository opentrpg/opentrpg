import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:opentrpg_core/core/realtime/realtime_events.dart';
import 'package:opentrpg_core/core/realtime/realtime_hub.dart';
import 'package:opentrpg_core/core/realtime/realtime_provider.dart';

class FakeRealtimeHub implements RealtimeHub {
  FakeRealtimeHub({this.failConnect = false});

  bool failConnect;

  String probeTransport = 'WebSockets';
  Object? probeError;
  int probes = 0;

  final List<String> connects = [];
  int disconnects = 0;
  int userConnects = 0;
  bool _user = false;

  final List<Set<String>> restarts = [];

  final _events = StreamController<CampaignEvent>.broadcast();
  final _statuses = StreamController<RealtimeStatus>.broadcast();
  final _rejections = StreamController<String>.broadcast();
  RealtimeStatus _status = RealtimeStatus.disconnected;
  final Set<String> _campaignIds = {};

  @override
  Stream<CampaignEvent> get events => _events.stream;

  @override
  Stream<RealtimeStatus> get statusChanges => _statuses.stream;

  @override
  Stream<String> get rejections => _rejections.stream;

  @override
  RealtimeStatus get status => _status;

  @override
  Set<String> get campaignIds => Set.unmodifiable(_campaignIds);

  @override
  bool get followsUser => _user;

  @override
  Future<void> connectUser() async {
    userConnects++;
    _user = true;
    if (failConnect) {
      setStatus(RealtimeStatus.disconnected);
      throw StateError('Fake connection failure');
    }
    setStatus(RealtimeStatus.connected);
  }

  @override
  Future<void> leaveUser() async {
    if (!_user) return;
    _user = false;
    if (_campaignIds.isNotEmpty) return;
    disconnects++;
    setStatus(RealtimeStatus.disconnected);
  }

  @override
  Future<void> connect(String campaignId) async {
    connects.add(campaignId);
    _campaignIds.add(campaignId);
    if (failConnect) {
      setStatus(RealtimeStatus.disconnected);
      throw StateError('Fake connection failure');
    }
    setStatus(RealtimeStatus.connected);
  }

  @override
  Future<void> restart() async {
    restarts.add({..._campaignIds});
    if (_campaignIds.isEmpty && !_user) return;
    setStatus(RealtimeStatus.connecting);
    if (failConnect) {
      setStatus(RealtimeStatus.disconnected);
      throw StateError('Fake connection failure');
    }
    setStatus(RealtimeStatus.connected);
  }

  @override
  Future<String> probe() async {
    probes++;
    final error = probeError;
    if (error != null) throw error;
    return probeTransport;
  }

  @override
  Future<void> leave(String campaignId) async {
    if (!_campaignIds.remove(campaignId) || _campaignIds.isNotEmpty || _user) return;
    disconnects++;
    setStatus(RealtimeStatus.disconnected);
  }

  @override
  Future<void> dispose() async {
    await _events.close();
    await _statuses.close();
    await _rejections.close();
  }

  void setStatus(RealtimeStatus status) {
    if (status == _status) return;
    _status = status;
    _statuses.add(status);
  }

  void emit(CampaignEvent event) => _events.add(event);

  void emitJson(Map<String, Object?> json) => emit(CampaignEvent.fromJson(json));
}

Override fakeRealtimeOverride([FakeRealtimeHub? hub]) =>
    realtimeHubProvider.overrideWithValue(hub ?? FakeRealtimeHub());
