import 'package:opentrpg_core/core/catalog/content_original.dart';
import 'package:opentrpg_core/core/characters/change_request.dart' show ChangeRequestItem;
import 'package:opentrpg_core/features/items/data/models.dart' show ItemSummary;

import '../../i18n/glossary.dart';
import '../data/starting_equipment_models.dart';

String itemTerm(
  String name, {
  String? index,
  String? contentLanguage,
  ContentOriginal? original,
  String? language,
}) {
  final magic =
      glossaryTerm(GlossaryGroup.magicItems, index: index, name: name, language: language) != null;
  return elementTerm(
    magic ? GlossaryGroup.magicItems : GlossaryGroup.items,
    name,
    index: index,
    contentLanguage: contentLanguage,
    original: original,
    capitalize: true,
    language: language,
  );
}

String sentItemName(String name, {String? originalName, String? index}) =>
    originalName != null ? name : itemTerm(name, index: index);

String equipmentItemName(StartingItem item) =>
    item.originalName != null ? item.name : itemTerm(item.name, index: item.item);

String equipmentCategoryItemName(EquipmentCategoryItem item) =>
    item.originalName != null ? item.name : itemTerm(item.name, index: item.index);

String equipmentCategoryName(StartingCategoryPick pick) => pick.originalName != null
    ? pick.name
    : localizedTerm(GlossaryGroup.equipmentCategories, pick.name, index: pick.category);

String summaryItemName(ItemSummary item, {String? language}) {
  final rawIndex = item.raw['index'];
  return itemTerm(
    item.name,
    index: item.index ?? (rawIndex is String ? rawIndex : null),
    contentLanguage: item.raw.isEmpty ? null : contentLanguageOf(item.raw),
    original: ContentOriginal.fromJson(item.raw['original']),
    language: language,
  );
}

String? changeItemName(ChangeRequestItem? item) => item == null
    ? null
    : sentItemName(item.name, originalName: item.originalName, index: item.index);
