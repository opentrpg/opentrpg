# Auth and response cache

## Session (`core/auth`)
- Tokens live in a `SecretStore`: the platform keystore (Android Keystore, Secret Service on
  Linux) or, where none exists (a Linux desktop without Secret Service, where the secure storage
  plugin aborts the process instead of failing), memory only. Never plain files. The access token
  and its expiry are also cached in memory so the HTTP interceptor does not hit the keystore on
  every request.
- Renewal (`SessionRenewal`, built next to the client in `api_client_provider.dart` and exposed as
  `sessionRenewalProvider`) is shared by HTTP and the realtime hub, with one refresh in flight at a
  time (the server rotates the refresh token, so two parallel refreshes would race). It renews
  before the token expires (`validToken`: within one minute, or a quarter of the lifetime for short
  tokens) and on the first `401` (`renew`, which skips the call when another request already
  renewed). The refresh call is built from the client itself, never by reading
  `authRepositoryProvider`: that provider watches the client, and the cycle made every refresh
  fail in debug builds with a `CircularDependencyError` before reaching the server.
- `AuthInterceptor` adds the bearer token from `validToken` and replays a `401` once with the
  renewed one. A refresh rejected by the server (a `4xx` other than `408`/`429`, or no refresh
  token) ends the session: tokens are cleared and `AuthController.onSessionExpired` marks it
  ended (`sessionEndProvider`) while the user stays signed in on cached data, read only
  (`canWriteProvider`). Later calls fail before sending with a `SessionExpiredException`
  (`isSessionEnded`; `getCached` serves the cache as it does offline), and a write asks again.
  A refresh that cannot reach the server or gets a `5xx` is a network failure: the app goes
  offline (read only) and the next request retries the renewal; it is never a session end.
- Session ended sheet (`features/auth/ui/session_ended_*.dart`, mounted in `OpenTrpgApp` for
  phone and desktop): a bottom sheet over the current screen, shown once per prompt and never
  stacked. "Sign in again" (`AuthController.signInAgain`) goes to sign in with the email filled
  in and, for the same user, back to the previous location (`signInReturnProvider`, read by
  `authRedirect`); "View offline" closes it. The connection band and the next write reopen it.
- Startup restore needs a stored refresh token and a successful `/auth/me` (renewed if needed).
  When the server cannot be reached and a user was saved on the device, the session starts
  offline with that user (ADR 0002) and is confirmed once the server answers. Rejected or
  unreachable without a saved user falls back to the login screen; tokens are only cleared when
  the server rejects them.
- `CachedUserStore` keeps the last known user (saved on login, refresh and `/auth/me`); it is null
  without persistence (most tests).
- Sign-in form: email and password sit in one `AutofillGroup`, so a password manager fills both
  as one login; a successful sign-in calls `TextInput.finishAutofillContext` so it can offer to
  save them.
- Logout revokes the refresh token best effort and always clears the local session. A server
  switch ends the session locally without a request (the tokens belong to the previous server).
  Closing a session also drops the cached user and the offline data.
- Session scope (`core/app/session_scope.dart`): both hosts run the app inside `SessionScope`,
  which owns the `ProviderScope`. When a signed-in session ends (logout, `signOutLocally` for a
  server switch or "Sign in again"), `AuthController` calls `sessionResetProvider` and the scope
  rebuilds the `ProviderScope` with a new key: the whole container is disposed and a fresh one
  starts from the host overrides, so no provider (lists, details, realtime, To do, drafts,
  desktop tabs) keeps the previous user's state and the next sign-in fetches everything from the
  server. Riverpod keeps the previous value while an async provider rebuilds, so invalidating
  providers one by one would still paint the old data for a frame. Nothing user-scoped needs to
  watch the session: new providers are covered by default. Only the "Sign in again" return
  (`signInReturnProvider`) is carried into the new container. Device state lives in preferences
  or host overrides and comes back as before. Ending a session that was never signed in (a
  server switch from the login) does not reset. On the desktop the projector window closes with
  the container (the encounter undo history, the DM feed and the projector scene live in it).
- What a user leaves in the preferences (level-up drafts, dice history and favorites, To do seen
  marks, the offline library list, the projector images of a table) is stored under
  `userPreferenceKeyProvider(key)` (`core/storage/user_preferences.dart`), `user.<user id>.<key>`
  while signed in, like the desktop workspace: the next user on the device never sees it and the
  same user finds it again after signing back in. Device settings (theme, motion, alerts, window
  layout) keep plain keys.
- `UserRole.label` and the other model labels resolve through the device language
  (`lookupCoreLocalizations(deviceLocale())`) because models have no `BuildContext`.

## Response cache (`core/cache`)
- Stores the last successful answer of each read-only GET so screens show without a connection
  (ADR 0002). Key: the path plus the query sorted by name, null values dropped. Stored per user:
  while signed in the stored key is `user:<user id>` followed by that key (`ApiClient.cacheOwner`,
  read from `sessionUserIdProvider` on every request), so the offline fallback only ever serves
  the signed-in user's own answers, even when a clear failed. The stale-data marks use the plain
  key.
- SQLite through drift in the app (`response_cache.sqlite` in the documents directory); a
  volatile in-memory cache is the default for tests until `main.dart` installs the SQLite one.
  One table, `cached_responses (key, body, fetched_at)`, with the JSON body as received and no
  schema per entity; `fetched_at` is milliseconds since the epoch (UTC).
- A write whose answer is the same body as a cached GET stores it under that GET's key
  (`ApiClient.writeThrough`, `storeCached`): the campaign detail (edit, settings, ownership
  transfer), the stash (take, give back, money), a session (edit, RSVP, start, summary), a shop
  (bulk add), the D&D 5e party (rests, new day, levels, adjust). The character sheet stores every
  answer it applies (`CharacterController.apply`, so every system sheet write) and its patched
  tracking deltas; the character list and the 5e party store their patched lines too. Without it,
  offline (or an offline cold start) showed the values of the last GET, before the session's
  writes and deltas.
- `prune` keeps the newest rows (searches and pages add up) and drops the oldest first. Prefix
  removal uses `substr`, not `LIKE`: `LIKE` is case-insensitive and treats `%` and `_` as
  wildcards.
- `StaleData` records which keys were last served from the cache because the server was
  unreachable (key to receive time); a later successful read removes the key. A `StaleScope`
  names a path and, unless `exact`, everything below it; screens show the oldest receive time in
  their scope as the stale-data indicator.
- `CacheMaintenance.clearAll` empties the API answers and the downloaded images, used by the
  profile's clear-cache action, by logout and by a server switch. Downloaded library PDFs stay:
  the user removes them explicitly. A cache that cannot be cleared is overwritten later.
