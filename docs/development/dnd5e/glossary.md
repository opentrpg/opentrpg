# D&D 5e glossary (ADR 0013)

Code: `app/packages/dnd5e/lib/i18n/`.

## Language

- SRD English is the default; the Spanish terms are the `es` translation.
- `glossaryLanguage()` (`glossary_language.dart`) returns `deviceLocale().languageCode`, the language the app resolves for its UI (the first device language it supports, `en` otherwise), so it matches `context.l5e`; tests run with an `en` device and see English.
- Every function that returns UI text takes an optional named `String? language` (default `glossaryLanguage()`), so call sites do not change. With `es` the output is the Spanish data; otherwise the SRD name of the content is returned (`glossaryTerm` is null, `coinLabel('gp')` is `gp`, `featureLabel` is the SRD original, `spellMeasureLabel` returns the text as given, `glossaryIndexesMatching` is empty because the server already matches SRD names).
- Elements from the catalog (classes, subclasses, races, subraces, conditions, items) go through `elementTerm`: the glossary is used only when the element came back with a `language` other than the device language and no `original` (`usesGlossary`), i.e. the server had no translation. Otherwise the server's resolved name wins, so a pack translation (inline `localized` or a translation pack) replaces the glossary field by field, and a pack written in Spanish keeps its own names. Without a `language` (sheet names, attacks, vocabulary) the glossary applies as before.
- One rule, `usesGlossary(contentLanguage, translated:)`: the glossary applies only when the server had no translation. Sheet `features[].language` (always set), `feats[].language` (null when the feat is not in the catalog) and `resources[].language` (null for player-named resources) say which language the name came out in: when it equals the device language the name is shown as sent (`featureName`). Names without a `language` (classes and subclasses, traits, counters, attacks, entities) pass `translated: originalName != null`. Feats and resources have no glossary entries, so only feature names and attack names change today.
- Class names on the sheet, in the level-up wizard and in the catalog go through `classLabelOf` (`class_theme.dart`): the glossary for an SRD class in Spanish, otherwise the name the server sent (already in the request language for a pack class). `ClassTheme` holds no name of its own. A spell source is named by the character's class, then by its granted spellcasting name, never by its index (`spellSourceLabel`).
- SRD-only names with no translation in the base pack also come from the glossary: backgrounds (`GlossaryGroup.backgrounds`) and the level choice names of `seed/srd/level-choices.json` (feature terms, shown through `displayName` on level-up and sheet choices). A test keeps every SRD level choice name and background covered.
- The damage defenses of SRD creatures (`glossaryDamageDefenses`, phrases such as "bludgeoning, piercing, and slashing from nonmagical weapons") are translated whole through `damageDefenseLabel`; a single damage type falls back to the damage type glossary.
- Vocabulary that is not a catalog element (damage types, weapon properties, equipment categories, sizes, creature types, languages, coins, schools) keeps `localizedTerm`.
- Tests switch the glossary language with `debugGlossaryLanguageOverride = 'es'` and reset it to null in `tearDown`; a widget test in Spanish uses `useSpanish` (`test/helpers/spanish_locale.dart`), which also sets the test locales, so the UI and every text built without a context read in Spanish.
- SRD monsters: `monsterName(name, index:, contentLanguage:, original:)` follows `usesGlossary` like `elementTerm`, looks up the index and then the name (`monsterIndexOf` drops the SRD `, X Form` suffix and folds `/`). `BeastSummary.displayName` and `Combatant.displayName` (creatures only, by name, so a DM rename stays) use it. `creatureMatches` and `creaturesMatching` (`beast_labels.dart`) match the shown, SRD and original names locally and add the server's matches (pack and translation-pack names); the compendium beasts tab and the add-creature dialog both use them.
- Options, grants and replaced items of origin and level-up choices are named by `choiceItemName` (`characters/domain/choice_item_names.dart`) on the choice cards, the grant line, the replace chips and both reviews: a name the server already translated (`originalName`) is shown as sent; otherwise a skill (or a skill expertise) through the catalog, a tool or weapon (or a tool expertise) through the item glossary by index a language through the language glossary, a subclass through the subclass glossary and a class option (`OptionSet`) through `featureName`, so a feature the glossary knows (Evasion) reads as on the sheet while the other option names stay as the content gives them. Origin choices are titled like level-up choices (`OriginChoice.displayName`, `featureName`): a first-level class choice such as Fighting Style reads in the device language on the step, its errors and the review. An index the glossary does not know that the server sent as the name is shown in words, never as the raw id.
- The past choices of the sheet (`CharacterChoicesSection`: picks, replaced items, feat) follow the same rule through `choiceItemShown`: a pick the server translated (`originalName`, such as a skill or a pack option) is shown as sent, an SRD language, tool or weapon the server sent untranslated reads through the glossary.
- The level-up class step and review name the new features like the sheet (`LevelUpFeature.displayName`, `LevelUpNewFeature.displayName`, `featureName` unless the server sent `originalName`), with the SRD name dimmed under a glossary translation.
- Item names the server sends with `originalName` and `index` (transactions, change requests) go through
  `sentItemName`: as sent when translated, otherwise the item glossary by index.
- `goldCoinLabel` is a getter: it must follow the language, not be computed once.

## Data

- Spanish data lives in `i18n/glossary_es/*.dart` (public names such as `glossaryClasses`, `glossaryItems`, ...), keyed by SRD `index`. `glossary.dart` re-exports everything.
- Translation data is exempt from the loose-strings scan (`dnd5e_loose_strings_test.dart` skips `i18n/`).
- `spanish_phrases.dart` is Spanish-only grammar (plural, article, numbers in words) for `es`; callers in English must not use it.

## Rules

- The terms are loose community vocabulary, never text taken from a book.
- Rules texts and the proper names of spells, features and feats stay as the SRD or the content pack give them.
- Magic items and SRD monsters are translated too, by project decision; the SRD name shows attenuated in the detail. Monster names follow the usual Spanish D&D names where well known, otherwise a literal translation; names that are the same in Spanish (goblin, kobold, aboleth...) are listed in the glossary test.
- A term the glossary does not know shows the original name: never a blank or the key.
