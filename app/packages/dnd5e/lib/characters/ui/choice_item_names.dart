import '../../catalog/domain/equipment_names.dart';
import '../../l10n/dnd5e_l10n.dart';
import '../models.dart';

String choiceItemName(
  Dnd5eLocalizations l,
  String? kind,
  String index,
  String name, {
  String? originalName,
}) {
  if (originalName != null) return name;
  return switch (kind) {
    'Tool' => itemTerm(name, index: index),
    _ => name,
  };
}

LevelUpOption choiceOptionForDisplay(Dnd5eLocalizations l, String? kind, LevelUpOption option) {
  final name = choiceItemName(
    l,
    kind,
    option.index,
    option.name,
    originalName: option.originalName,
  );
  return name == option.name ? option : option.copyWith(name: name);
}

String choiceItemsText(Dnd5eLocalizations l, String? kind, Iterable<ChoiceItem> items) =>
    items.map((i) => choiceItemName(l, kind, i.index, i.name)).join(', ');
