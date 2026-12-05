import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:opentrpg_core/core/projector/table_projector.dart';

class FakeProjectorOutput implements ProjectorOutput {
  final shown = <TableScene>[];
  final refreshed = <TableScene>[];

  @override
  Stream<void> get closed => const Stream.empty();
  @override
  Future<void> open() async {}
  @override
  Future<void> show(TableScene scene) async => shown.add(scene);
  @override
  Future<void> refresh(TableScene scene) async => refreshed.add(scene);
  @override
  Future<void> reframe(Rect view) async {}
  @override
  Future<void> pause(bool paused) async {}
  @override
  Future<void> close() async {}
}

TableScene tableScene({String mapId = 'm1', String signature = 'm1'}) => TableScene(
  mapId: mapId,
  mapName: 'Costa de las Brumas',
  aspectRatio: 2,
  image: Uint8List(0),
  view: const Rect.fromLTWH(0, 0, 1, 1),
  signature: signature,
);
