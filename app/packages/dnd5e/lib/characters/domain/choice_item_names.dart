import '../../catalog/domain/equipment_names.dart';
import '../../i18n/glossary.dart';
import '../../l10n/dnd5e_l10n.dart';
import 'character_format.dart' show skillIndexes, skillLabel;
import '../models.dart';

String choiceItemName(
  Dnd5eLocalizations l,
  String? kind,
  String index,
  String name, {
  String? originalName,
}) {
  if (originalName != null) return name;
  final shown = switch (kind) {
    'Skill' => skillLabel(l, index, name),
    'Expertise' when skillIndexes.contains(index) => skillLabel(l, index, name),
    'Tool' || 'Weapon' || 'Expertise' => itemTerm(name, index: index),
    'Language' => localizedTerm(GlossaryGroup.languages, name, index: index, capitalize: true),
    'Subclass' => localizedTerm(GlossaryGroup.subclasses, name, index: index),
    'OptionSet' => _optionName(index, name),
    _ => name,
  };
  return shown == index && _id.hasMatch(index) ? _titleOf(index) : shown;
}

String _optionName(String index, String name) {
  final term = glossaryTerm(GlossaryGroup.classOptions, index: index);
  return term == null ? featureName(name) : capitalizeFirst(term);
}

final _id = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)+$');

String _titleOf(String index) => index.split('-').map(capitalizeFirst).join(' ');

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
    items.map((i) => choiceItemShown(l, kind, i)).join(', ');

String choiceItemShown(Dnd5eLocalizations l, String? kind, ChoiceItem item) =>
    choiceItemName(l, kind, item.index, item.name, originalName: item.originalName);
