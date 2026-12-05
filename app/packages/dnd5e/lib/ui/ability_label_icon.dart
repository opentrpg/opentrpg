import 'package:opentrpg_core/core/theme/icons.dart';

import '../catalog/domain/catalog_format.dart';
import '../characters/models/sheet_stats.dart' show abilityKeys;
import '../l10n/dnd5e_l10n.dart';
import 'rule_icons.dart';

AppIcons? abilityIconOfLabel(String label) {
  final text = label.trim().toLowerCase();
  for (final locale in Dnd5eLocalizations.supportedLocales) {
    final l = lookupDnd5eLocalizations(locale);
    for (final key in abilityKeys) {
      final name = abilityLabel(l, key).toLowerCase();
      if (text == key || text == name || text.startsWith('$name ')) return abilityIcon(key);
    }
  }
  return null;
}
