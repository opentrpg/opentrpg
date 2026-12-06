# Realtime (`core/realtime`)

## Hub
- `RealtimeHub` is the connection to `/hubs/campaign`, one per app. It is open while the user scope
  follows it (`connectUser`, no campaign joined) and follows every campaign whose shell is mounted (on
  desktop, every campaign open in a tab, the hidden ones included): `connect` adds a campaign and
  joins it on the same connection, `leave` sends `LeaveCampaign`; the connection closes when neither
  the user scope (`leaveUser`) nor any campaign follows it. The server keeps the sequence per connection and campaign.
  `SignalRRealtimeHub` implements it; tests use a fake. `campaignIds` changes synchronously with
  `connect` and `leave`, before the connection completes. The status is the connection's, shared
  by every campaign; a new connection, a restart and a reconnection join every followed campaign.
- A join the server refuses (not a member, deleted campaign) drops only that campaign: it leaves
  the followed set, the hub reports it on `rejections` and the connection stays up for the others
  (a timeout or a lost connection still fails the whole connection). Its `CampaignRealtime` reports
  `disconnected`, does not retry until `retryNow`, and reloads the campaign list.
- The JWT goes in the `access_token` query parameter. Negotiate and every reconnection take it from
  `SessionRenewal.validToken`, the same renewal the HTTP client uses, so a token about to expire is
  renewed first. A `401` from the hub (`HttpError` 401) calls `onUnauthorized`, which renews the
  session, and the hub tries once more with the new token before it reports `disconnected`.
- Nothing can leave the hub stuck: `start` and the join give up after `startTimeout`, a
  reconnection longer than `reconnectingTimeout` is abandoned (the package's attempts have no
  timeout and may hang on a dead route) and `restart` (network change) throws the connection away
  without waiting. Each time the hub ends `disconnected`, `CampaignRealtime` retries with its own
  growing delays and always a brand-new connection (new sockets, new DNS lookup).
- The hub only emits a status when it changes, so `CampaignRealtime` adopts the hub's status after
  every connect or restart, and a failed attempt that ends after a newer one already connected
  takes the live status instead of scheduling a retry. Its state never lags behind the hub.
- Keep-alive 15 s and server timeout 30 s: the server closes a client it has not heard from in
  60 s, which must be at least twice the keep-alive; the client timeout must be at least twice the
  server ping.
- `HubLink` is the part of `HubConnection` the hub uses, so tests replace it (`HubLinkFactory`).
- TLS: the package clients are plain `dart:io`, so they inherit the user CAs of
  `HttpOverrides.global` (`trust_store.dart`). A certificate pinned for the server host is accepted
  by running the connection inside a zone with `PinnedHttpOverrides`.
- `probe` opens throwaway connections trying WebSockets, ServerSentEvents and LongPolling in that
  order and answers with the first that connects; it does not touch the campaign connection.
- `signalr_hub_connecting.dart` is a `part` because connecting, joining and wiring the callbacks
  use the private state of the hub.
- `HubLink.invoke` takes nullable arguments; the package only accepts `List<Object>`, so
  `SignalRHubLink` sends `null` as an object whose `toJson` is `null`.

## Sequence (`event_sequence.dart`)
- The server numbers the events of each campaign (`seq`) and sends with each the previous `seq`
  that connection got (`prev`); see the server notes (`docs/development/server/api-endpoints.md`).
- `EventSequence` keeps the last `seq` applied per followed campaign, in memory only: an app
  restart joins fresh and loads as usual. Following a campaign it has no chain for forgets the
  chains of campaigns no longer followed; a disconnect (network loss, leaving the shell) keeps them,
  so the next join resumes.
- The join sends `JoinCampaign(campaignId, last)`. The returned current `seq` is taken only on a
  fresh join (`last` empty); on a resumed join `last` moves only with the replayed chain or
  `sync.gap`, because the join result may be handled before the replayed events. Events with `seq <= last` are dropped (replays after a reconnection, a repeated
  join). A `prev` that is not `last` means something was lost: the event is applied and a `SyncGap`
  follows. `sync.gap` from the server becomes the same `SyncGap`. Events with `prev: null` (sent
  to a connection not joined to their campaign) and events of other campaigns pass through without
  touching `last`; a `prev: null` event of the followed campaign is remembered by `seq`, so its
  later replay in the chain is not applied twice.
- Replayed events reach the same stream as live ones, so notices fire for them too.

## Campaign link (`realtime_provider.dart`)
- `CampaignRealtime` lives while the campaign shell is mounted. Without network or session, or
  once the session ended, it does not try and reports `offline`; everything else comes from the hub, never from the outcome of HTTP
  requests. A failed connection is retried with `retryDelays` (the last repeats) or at once with
  `retryNow`.
- A change of `networkGeneration` restarts the connection at once.
- On desktop every tab keeps its campaign shell mounted, so a campaign open in a hidden tab keeps
  its link and its events invalidate as usual; the hidden screens are paused and fetch what was
  invalidated when their tab comes back. Closing a tab leaves only that campaign.
- Every `connected` clears the failed-request mark of the connectivity controller: the server
  answered, so writes are enabled again.
- A reconnection refreshes nothing by itself: the join replays what was missed. `SyncGap` runs
  `CampaignRefresher.refreshAll`, which also reloads the DM activity history and calls
  `GameSystemUi.onRealtimeRefresh` (D&D 5e reloads the encounter). It covers what member and
  invitation events would have refreshed: the campaign detail (name, role, members) is fetched
  again in place (`CampaignDetailController.reload`, keeping the old value if it fails, so the
  shell never flashes a loading or error state), and the campaign invitations, my invitations and
  my campaigns are invalidated.
- The first join has nothing to replay, so when it comes after a failed attempt or after the link
  started `offline` (the screens loaded while the hub was down, or from the offline cache on a cold
  start without network) it runs `refreshAll` too: a character sent for approval meanwhile
  reaches the DM table's "To approve".
- Any join also runs `refreshAll` while `staleDataProvider` holds a key under
  `/campaigns/<id>`: a screen first opened from the cache during an outage is older than what the
  join replays.
- Events of another campaign skip the campaign refresher; user-wide events reach the user link below.
- `members.updated` reloads the whole campaign detail (`CampaignDetailController.reload`), not only its
  members, so `myRole` follows a role change or an ownership transfer; when the user's own role changed
  it also runs `refreshAll` (what they may see changed) and the router leaves a view of the old role.
  The reload runs only while the detail provider is alive and keeps the old value if it fails.
- `CampaignRefresher` maps each event to the providers it invalidates. Notes: `lore.updated` reloads
  the lore list and that entry (`refreshAll` too); `campaign.updated` reloads the campaign detail
  (name, settings, role), the stash and the content packs; `campaign.deleted` reloads the campaign
  list and the shell goes home with a notice, as on `membership.removed`; `library.updated` reloads the
  campaign's recommended documents and the global library; the pending counter of
  the app bar derives from the change request lists; shop and stash events, and `refreshAll`, reload
  the transactions ledger (trades and stash moves write it); a map update refreshes every map (deleting one
  unlinks pins of others); the fog event refetches the map (new mask revision) and the players'
  pins depend on it; events of the campaign's game system arrive as `UnknownCampaignEvent` and go
  to `GameSystemUi.onRealtimeEvent`, ignored when the system does not know them.
- An event about one character (`character.updated`, rest and change request events, level grants)
  reloads that character's sheet and inventory, and refreshes only its line of the campaign character
  list (`CharacterListEntries`, `GET /campaigns/{id}/characters/{characterId}`) when the list is
  mounted. Requests for list lines wait one frame (16 ms): one character in that window fetches its
  line; several characters, an event without a character, a line not in the list, a renamed one (the
  server sorts by name) or a failed request reload the whole list. An older line response than the
  last one asked for, or one that arrives after the list was rebuilt, is dropped. The offline cache
  keeps the last full list. The inventory is still reloaded on every `character.updated` of the
  character: inventory operations raise the same event, with nothing to tell them apart.
- Tracking deltas (`character_delta.dart`): a `character.updated` may carry `delta` (`version`, `base`, and for the owner
  and DMs `updatedAt`, `hitPointsCurrent`, `temporaryHitPoints`, `resources` `{id, key, used}`). An unknown field, a
  wrong type or `version <= base` drops the delta and the event works as an id-only one. With a delta,
  `applyCharacterDelta` patches instead of refetching: the list line (`CharacterListEntries.applyDelta`), the sheet
  (`CharacterController.applyDelta`) and, through `characterDeltaFeedProvider`, the 5e party member; the inventory is
  not touched. Each one patches only when it holds exactly `base` and nothing is loading for it (for the list also no
  line request pending); a held version at or after `version` already has the change; anything else (a gap, a list or
  sheet still loading, a shared delta on a view that shows hit points, a system without `GameSystemUi.deltaPatch`)
  falls back to the refetch above for that view. The encounter reloads on every delta. The JSON patch is the system's
  (`Dnd5eDeltaPatch`): hit points, temporary hit points, `updatedAt`, `version`, and for each resource its `used` in
  `resources` and `combat.resources`, the `uses.current` of the feature, feat or counter action it backs, the panel
  rows that show or cost it (`uses`, `costUses`, `available`); it mirrors the server's rule, so the patched sheet is the one the server would send.
- `message.read` reaches the sender, the reader and the campaign's DMs: it reloads the messages and
  the unread count, so a message read on one device stops counting as unread on the others.
- A write's HTTP response can arrive after the hub already delivered that write's delta and newer
  ones (the server publishes before it answers). `CharacterController.apply` therefore keeps the
  held sheet when the response's `version` is older than the held one (both must be numbers); the
  lists are still invalidated. The 5e party writes and the encounter writes do the same per
  character (`PartyMember.version`, a combatant's `character.version`): a held member or
  combatant at a newer version stays, the rest of the response is taken.
- `message.read` reaches the sender and the reader: it reloads the messages and the unread count, so
  a message read on one device stops counting as unread on the others.
- Apart from deltas, events only carry ids; the app fetches again over HTTP whatever changed. `CampaignEvent.fromJson`
  matches keys ignoring case and gives `UnknownCampaignEvent` for a type the core does not know.

## User link (`user_realtime.dart`)
- `UserRealtime` (watched by the app root) keeps the hub's user scope while the user is signed in, the
  session has not ended, there is network and the app is in the foreground (`AppForeground`: shown or
  resumed, not hidden); otherwise it leaves the user scope, so sign-out, session end and going to the
  background close the connection unless a campaign still follows it. Signing out also disposes the
  whole provider scope, hub included.
- The server sends what changes a user's campaigns list or invitations (`invitation.received`,
  `membership.removed`, `members.updated`, `campaign.updated` of a rename, `campaign.deleted`) to every
  connection of each affected user, joined to the campaign or not. Any of those types, of any
  campaign, runs `refreshUserScope`: `reloadUserScope` invalidates my invitations, my campaigns and
  my sessions, so Home, the desktop sidebar and the badges follow with or without a campaign open.
- A failed connection is retried with `realtimeRetryDelays`; a network change restarts it when no
  campaign link does. A `connected` after a lost connection or a failed attempt runs
  `reloadUserScope` (nothing replays the user scope); resuming the app reconnects the same way and
  `HomeRefresh` also reloads Home after a long background.
- No screen has a manual refresh gesture (the source scan `no_manual_refresh_test.dart` enforces it):
  every view follows these events, and an error state keeps its retry button.

## UI
- Connection state is reported in the Server screen, never as a constant bar. A band only appears
  when writes are blocked; a reconnection, failed or not, shows no band.
- `RealtimeStatusIcon`: rune seal in the app bar (pulsing green when connected, still grey
  otherwise). With a `campaignId` it shows that campaign's link (inline next to the campaign name);
  without one, the user link (`userRealtimeProvider`), inline next to the brand on Home.
- `ConnectionBanner`: a thin `stoneRaised` band with `boneMuted` text and a `blood` stripe, never
  an accent fill, only while writes are disabled and the hub is not connected: "Offline · read
  only" with Retry, or with "Sign in again" when the session ended (it reopens the session ended
  sheet), shown even while connected.
- `ServerLiveConnection` (Server screen) shows the hub's live state from `liveConnectionProvider`:
  connected, reconnecting, no connection, or not connected until the user signs in; when not
  connected, how long ago it last was.

## Connection diagnostics
- Four steps: `/health`, session (`/auth/me`), hub negotiate, a real hub connection and its
  transport. Steps are injected (`DiagnosticAction` receives the `CoreLocalizations`) so tests fake
  them; `diagnosticsProvider` wires the real ones. `run` never throws.
- The hub step also shows, on its own line, the transport of the live campaign connection
  (`GET /api/v1/realtime/status`, read before the probe opens its own connection); nothing when
  there is no live connection or the request fails.
- Without a session, steps 2-4 are skipped. A transport other than WebSockets gives a warning: the
  proxy does not forward `Upgrade`/`Connection`.
- `health` only accepts the body `Healthy`: another proxy, a router page or a captive portal may
  answer 200 to any path. `describeResponse` shows status, content type and the start of the body so
  the user can tell who answered.
- `NetworkReport` shows the network in use and a fresh DNS lookup of the server host (nothing in the
  app caches DNS); on mobile data without VPN a private address gets a hint, since the name then
  resolves to the LAN.
