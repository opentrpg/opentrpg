# Router (core/router)

- `app_router.dart` is the entry point; it exports `AppRoutes`, the redirects and the campaign
  shell routes. `routerProvider` serves the app; the desktop builds one router per tab with
  `createAppRouter`, bumping `refresh` when a provider of `appRouterRefreshProviders` changes.
- Redirects: without a configured server everything goes to the server screen; signed-out users
  only reach login and forgot-password; `/admin` is for admins. `campaignModeRedirect` keeps users
  in the view of their role: `/campaigns/:id` opens the DM table (DM, Owner), the player session
  (Player) or the general view while the role is unknown; `/dm` is DM-only and `/player`
  Player-only, and so are the DM pages pushed over the shell (`table`, `content-setup`,
  `assign-characters`, new or edited lore and sessions, a session summary). It returns null while
  the role is unknown and the router asks again once it is. The role cache feeds it, so a role
  that changes live (`members.updated`) takes the user out of a view they may no longer see, to
  the view of their new role.
- The sections of the campaign general view are full pages on the root navigator; characters have
  their own branch.
- `routerInitialLocationProvider` exists so tests can start the real router elsewhere.
- Routes of the registered game systems are appended to the table.
