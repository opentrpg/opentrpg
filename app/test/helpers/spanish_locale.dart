import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/i18n/glossary.dart';

void useSpanish(WidgetTester tester) {
  debugGlossaryLanguageOverride = 'es';
  tester.platformDispatcher.localesTestValue = const [Locale('es')];
  addTearDown(() {
    debugGlossaryLanguageOverride = null;
    tester.platformDispatcher.clearLocalesTestValue();
  });
}
