# Hosts and localization

## Hosts
- Two hosts run the same `OpenTrpgApp` from the core: the Android app (`app/lib`) and the desktop
  (`desktop/lib`). Each lists the game systems it brings (`hostGameSystems`); the core never
  imports a system.
- Both call `hostOverrides` before `runApp`. It installs the trust store first (user CAs on
  Android must be trusted before any `HttpClient` exists), then preferences, the response cache
  (pruned best effort), connectivity, the resume watcher (the network may have changed while the
  app was in the background) and the installed version (`package_info_plus`; null skips the
  update check). It must run after `WidgetsFlutterBinding.ensureInitialized`.
- The desktop adds the table projector (a second window with its own engine running
  `ProjectorApp`) and the sidebar-and-tabs interface. The main window size is set by the Linux
  runner (`linux/runner/my_application.cc`).
- Without a usable keyring libsecret aborts the process, so the desktop first probes it in a child
  process; without one the session lives in memory only.

## Localization
- Each package owns its catalog: `lib/l10n/<pkg>_en.arb` is the template and source of truth,
  `<pkg>_es.arb` the Spanish translation. `flutter gen-l10n` (configured in `l10n.yaml`) writes
  `CoreLocalizations` next to them.
- Locale follows the device; English is the fallback (first of `supportedLocales`).
- Text built without a `BuildContext` (controllers, models, notifications) uses `deviceLocale()`
  (`l10n/device_locale.dart`), which resolves the device languages of the running binding with
  the same rule as `MaterialApp` (`basicLocaleListResolution` over the supported locales), so it
  always matches the UI: with `pt-BR, es` the UI and these texts are both Spanish. The D&D 5e
  module does the same with `deviceDnd5eL10n()` (`appLocaleAmong`). No in-app language choice
  exists; the server keeps the device language of the user only for emails.
- Hosts pass the delegates of the systems they bring through
  `OpenTrpgApp(localizationsDelegates: ...)`.
- Keys are grouped per screen: `<screen><Element>`.
- `app/test/l10n/` fails on user-facing literals left in the code (files exempted are listed in
  `core_pending.txt`, which is empty and can only shrink) and on catalog ids nobody uses.
