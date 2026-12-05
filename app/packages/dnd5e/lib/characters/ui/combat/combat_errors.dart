import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/network/api_error.dart';
import 'package:opentrpg_core/core/ui/app_message.dart';
import 'package:opentrpg_core/features/campaigns/ui/feedback.dart';

import '../../../l10n/dnd5e_l10n.dart';
import '../../domain/device_l10n.dart';

String describeCombatError(
  Object error, {
  Map<int, String> byStatus = const {},
  Dnd5eLocalizations? l,
}) {
  final base = describeCharacterError(error, byStatus: byStatus);
  if (base == networkErrorMessage) {
    return (l ?? deviceDnd5eL10n()).combatOffline;
  }
  final detail = problemDetail(error);
  if (detail != null && !byStatus.containsKey(400)) return detail;
  return base;
}

Future<bool> runCombat(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
  Map<int, String> errors = const {},
}) {
  final l = context.l5e;
  return runAction(
    context,
    action,
    success: success,
    errors: errors,
    describe: (error, {byStatus = const {}}) =>
        describeCombatError(error, byStatus: byStatus, l: l),
  );
}

void showCombatMessage(BuildContext context, String message) {
  showAppMessage(context, message);
}
