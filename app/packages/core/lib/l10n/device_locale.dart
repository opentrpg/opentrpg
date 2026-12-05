import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'core_localizations.dart';

List<Locale> appPreferredLocales() => kDebugMode && BindingBase.debugBindingType() == null
    ? PlatformDispatcher.instance.locales
    : WidgetsBinding.instance.platformDispatcher.locales;

Locale appLocaleAmong(Iterable<Locale> supported, [Locale? device]) {
  final resolved = basicLocaleListResolution(
    device == null ? appPreferredLocales() : [device],
    supported,
  );
  return Locale(resolved.languageCode);
}

Locale deviceLocale([Locale? device]) =>
    appLocaleAmong(CoreLocalizations.supportedLocales, device);
