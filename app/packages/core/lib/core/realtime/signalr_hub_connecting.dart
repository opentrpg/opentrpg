part of 'signalr_realtime_hub.dart';

extension _HubConnecting on SignalRRealtimeHub {
  Future<void> _connect({bool renewed = false}) async {
    if (_disposed || !_wanted) return;
    final target = endpoint();
    if (target.baseUrl.isEmpty) throw StateError('No server configured');
    final url = '${target.baseUrl.replaceAll(RegExp(r'/+$'), '')}${SignalRRealtimeHub.path}';

    var connection = _connection;
    if (connection != null &&
        (_connectionUrl != url || connection.state == HubConnectionState.Disconnected)) {
      _detach();
      connection = null;
    }
    if (connection == null) {
      final token = await accessToken();
      if (token == null || token.isEmpty) throw StateError('Signed out');
      if (_disposed || !_wanted || _connection != null) return;
      connection = _build(url);
      _connection = connection;
      _connectionUrl = url;
    }

    switch (connection.state) {
      case HubConnectionState.Disconnected:
        _setStatus(RealtimeStatus.connecting);
        try {
          await runWithPinnedCertificate(target, connection.start).timeout(startTimeout);
        } catch (error) {
          if (!identical(_connection, connection)) return;
          debugPrint('Realtime: could not connect: $error');
          _detach();
          if (!renewed && SignalRRealtimeHub.isUnauthorized(error)) {
            await onUnauthorized?.call();
            if (!_disposed && _wanted && _connection == null) {
              return _connect(renewed: true);
            }
          }
          if (_connection == null) _setStatus(RealtimeStatus.disconnected);
          rethrow;
        }
      case HubConnectionState.Reconnecting:
        return;
      case HubConnectionState.Connecting ||
          HubConnectionState.Connected ||
          HubConnectionState.Disconnecting ||
          null:
        break;
    }
    if (!identical(_connection, connection)) return;
    try {
      await _joinAll(connection);
    } catch (_) {
      if (!identical(_connection, connection)) return;
      _detach();
      _setStatus(RealtimeStatus.disconnected);
      rethrow;
    }
    if (!identical(_connection, connection)) return;
    if (!_wanted) return _stop();
    _setStatus(RealtimeStatus.connected);
  }

  Future<void> _joinAll(HubLink connection) async {
    for (final campaignId in _campaigns.toList()) {
      if (!identical(_connection, connection)) return;
      if (!_campaigns.contains(campaignId) || _joined.contains(campaignId)) continue;
      final Object? current;
      try {
        current = await connection
            .invoke('JoinCampaign', [campaignId, _sequence.lastOf(campaignId)])
            .timeout(startTimeout);
      } catch (error) {
        if (error is TimeoutException ||
            !identical(_connection, connection) ||
            connection.state != HubConnectionState.Connected) {
          rethrow;
        }
        debugPrint('Realtime: the server refused to join $campaignId: $error');
        if (_campaigns.remove(campaignId)) _rejections.add(campaignId);
        continue;
      }
      if (!identical(_connection, connection)) return;
      _sequence.joined(campaignId, current);
      _joined.add(campaignId);
    }
  }

  Future<void> _leave(String campaignId) async {
    if (_campaigns.contains(campaignId)) return;
    if (!_wanted) return _stop();
    final connection = _connection;
    if (connection == null || !_joined.remove(campaignId)) return;
    try {
      await connection.invoke('LeaveCampaign', [campaignId]).timeout(startTimeout);
    } catch (error) {
      debugPrint('Realtime: could not leave $campaignId: $error');
    }
  }

  HubLink _build(String url) {
    final connection = _linkFactory(url, () async => await accessToken() ?? '');

    connection.onEvent((arguments) {
      final raw = arguments == null || arguments.isEmpty ? null : arguments.first;
      if (raw is! Map || _disposed) return;
      for (final event in _sequence.receive(raw)) {
        _events.add(event);
      }
    });
    connection.onReconnecting(() {
      if (!identical(_connection, connection)) return;
      _joined.clear();
      _setStatus(RealtimeStatus.reconnecting);
      _reconnectWatchdog?.cancel();
      _reconnectWatchdog = Timer(reconnectingTimeout, () {
        _reconnectWatchdog = null;
        if (!identical(_connection, connection)) return;
        debugPrint('Realtime: reconnection took too long, starting over');
        _detach();
        _setStatus(RealtimeStatus.disconnected);
      });
    });
    connection.onReconnected(() {
      if (!identical(_connection, connection)) return;
      _cancelWatchdog();
      if (!_wanted) return;
      unawaited(
        _serial(() async {
          if (!identical(_connection, connection)) return;
          try {
            await _joinAll(connection);
            if (identical(_connection, connection)) _setStatus(RealtimeStatus.connected);
          } catch (error) {
            debugPrint('Realtime: could not join again: $error');
            if (!identical(_connection, connection)) return;
            _detach();
            _setStatus(RealtimeStatus.disconnected);
          }
        }),
      );
    });
    connection.onClose(() {
      if (!identical(_connection, connection)) return;
      _detach();
      _setStatus(RealtimeStatus.disconnected);
    });
    return connection;
  }

  void _cancelWatchdog() {
    _reconnectWatchdog?.cancel();
    _reconnectWatchdog = null;
  }

  void _detach() {
    final connection = _connection;
    _connection = null;
    _connectionUrl = null;
    _joined.clear();
    _cancelWatchdog();
    if (connection != null) unawaited(_stopQuietly(connection));
  }

  Future<void> _stopQuietly(HubLink connection) async {
    try {
      await connection.stop().timeout(stopTimeout);
    } catch (error) {
      debugPrint('Realtime: error while stopping: $error');
    }
  }

  Future<void> _stop() async {
    final connection = _connection;
    _detach();
    _setStatus(RealtimeStatus.disconnected);
    if (connection != null) await _stopQuietly(connection);
  }
}
