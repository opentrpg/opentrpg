import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:opentrpg_core/core/motion/motion_settings.dart';

Widget reducedMotionBuilder(BuildContext context, Widget? child) =>
    MotionScope(reduced: true, child: child ?? const SizedBox.shrink());

class ReducedMotionSettings extends MotionSettingsController {
  @override
  MotionPreference build() => MotionPreference.reduced;
}

final Override reducedMotionOverride = motionSettingsProvider.overrideWith(
  ReducedMotionSettings.new,
);
