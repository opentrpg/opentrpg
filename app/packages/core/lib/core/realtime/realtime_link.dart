import 'dart:async';

import 'realtime_hub.dart';

const realtimeRetryDelays = [
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 15),
  Duration(seconds: 30),
  Duration(seconds: 60),
];

class RealtimeLink {
  RealtimeLink(this.hub);

  final RealtimeHub hub;
  bool alive = true;
  int attempt = 0;
  bool refused = false;
  Timer? retry;
}
