import 'package:material_ui/material_ui.dart';

import '../theme/app_icon.dart';
import '../theme/icons.dart';
import 'breakdown.dart';

Widget breakdownSourceIcon(
  BreakdownPart part, {
  double size = 20,
  Color? color,
  AppIcons? systemIcon,
}) {
  if (systemIcon != null) return AppIcon(systemIcon, size: size, color: color);
  switch (part.source) {
    case 'item':
      return AppIcon(AppIcons.treasure, size: size, color: color);
    case 'override':
      return Icon(Icons.edit, size: size, color: color);
    case 'ability':
      return Icon(Icons.bolt, size: size, color: color);
    case 'base':
      return Icon(Icons.tag, size: size, color: color);
    default:
      return AppIcon(AppIcons.book, size: size, color: color);
  }
}
