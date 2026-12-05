import 'package:opentrpg_core/l10n/device_locale.dart';

import '../../l10n/dnd5e_l10n.dart';

Dnd5eLocalizations deviceDnd5eL10n() =>
    lookupDnd5eLocalizations(appLocaleAmong(Dnd5eLocalizations.supportedLocales));
