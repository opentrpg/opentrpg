import 'realtime_events.dart';

enum RealtimeStatus { offline, disconnected, connecting, connected, reconnecting }

abstract interface class RealtimeHub {
  Stream<CampaignEvent> get events;

  Stream<RealtimeStatus> get statusChanges;

  Stream<String> get rejections;

  RealtimeStatus get status;

  Set<String> get campaignIds;

  Future<void> connect(String campaignId);

  Future<void> restart();

  Future<String> probe();

  Future<void> leave(String campaignId);

  Future<void> dispose();
}
