import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/projector/table_projector.dart';
import '../../../../core/realtime/app_visibility.dart';
import '../../data/fog.dart';
import '../../data/maps_controllers.dart';
import '../../data/models.dart';
import '../map_viewer_geometry.dart';
import 'fog_brush.dart';

List<TableScenePin> tableScenePins(MapDetail map, FogMask? mask) => [
  for (final pin in mapAsPlayersSee(map, mask).pins)
    TableScenePin(
      x: pin.x,
      y: pin.y,
      title: pin.title,
      icon: pin.icon.apiValue,
      color: pin.color,
      labelOffsetX: pin.labelOffsetX,
      labelOffsetY: pin.labelOffsetY,
    ),
];

String tableSignature(MapDetail map, int edits, List<TableScenePin> pins) {
  String f(double v) => v.toStringAsFixed(3);
  final text = pins
      .map(
        (p) =>
            '${f(p.x)},${f(p.y)},${p.title},${p.icon},${p.color},'
            '${p.labelOffsetX},${p.labelOffsetY}',
      )
      .join(';');
  return [map.id, map.fogVersion, edits, text].join('|');
}

FogMask? defaultTableMask(MapDetail map) =>
    map.hasFog ? FogMask.filled(FogBrush.newMaskSide, map.aspectRatio, FogMask.covered) : null;

class LiveMapViews extends Notifier<Set<Object>> {
  @override
  Set<Object> build() => const {};

  void follow(Object view, bool following) {
    if (!ref.mounted || state.contains(view) == following) return;
    state = following ? {...state, view} : ({...state}..remove(view));
  }
}

final liveMapViewsProvider = NotifierProvider<LiveMapViews, Set<Object>>(LiveMapViews.new);

final tableLiveFollowerProvider = Provider<void>((ref) {
  final mapId = ref.watch(tableProjectorProvider.select((s) => s.open ? s.live?.mapId : null));
  if (mapId == null) return;
  if (ref.watch(liveMapViewsProvider).isNotEmpty && ref.read(appVisibleProvider)()) return;
  final map = ref.watch(mapDetailControllerProvider(mapId)).value;
  if (map == null || map.id != mapId) return;
  final version = map.fogVersion;
  final fog = version == null ? null : ref.watch(mapFogProvider((mapId: mapId, version: version)));
  if (fog != null && !fog.hasValue) return;
  final image = fog?.value;
  final mask = image?.mask ?? defaultTableMask(map);
  final pins = tableScenePins(map, mask);
  final signature = tableSignature(map, 0, pins);
  final live = ref.read(tableProjectorProvider).live;
  if (live == null || live.mapId != mapId || live.signature == signature) return;
  final scene = live.withContent(
    fog: image?.png ?? mask?.encodePng(),
    pins: pins,
    signature: signature,
  );
  unawaited(ref.read(tableProjectorProvider.notifier).refresh(scene).catchError((Object _) {}));
});
