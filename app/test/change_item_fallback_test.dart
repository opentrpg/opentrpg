import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/characters/change_detail.dart';
import 'package:opentrpg_core/l10n/core_localizations.dart';

import 'helpers/character_fakes.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  String unnamedRemoval() {
    final detail = describeCoreChange(
      makeChangeRequest(type: 'RemoveItem', payload: const {'itemId': 'i1', 'quantity': 1}),
    );
    return (detail! as RemoveItemDetail).name;
  }

  for (final language in ['en', 'es']) {
    test('an unnamed item to remove is named in the UI language ($language)', () {
      binding.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(binding.platformDispatcher.clearLocalesTestValue);
      expect(unnamedRemoval(), lookupCoreLocalizations(Locale(language)).changeDetailItemFallback);
    });
  }
}
