import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/activity/activity_repository.dart';
import '../../features/activity/dm_feed.dart';
import '../../features/campaigns/data/campaigns_controller.dart';
import '../../features/characters/data/character_refresh.dart';
import '../../features/characters/data/characters_controller.dart';
import '../../features/content_packs/data/campaign_content_packs_controller.dart';
import '../../features/items/data/items_controllers.dart';
import '../../features/library/data/library_controllers.dart';
import '../../features/lore/data/lore_controllers.dart';
import '../../features/maps/data/maps_controllers.dart';
import '../../features/session/data/session_controllers.dart';
import '../../features/sessions/data/sessions_controllers.dart';
import '../cache/stale_data.dart';
import '../catalog/catalog_sources.dart';
import '../systems/system_registry.dart';
import 'realtime_events.dart';

void refreshUserScope(Ref ref, CampaignEvent event) {
  switch (event) {
    case InvitationReceived() ||
        MembershipRemoved() ||
        MembersUpdated() ||
        CampaignUpdated() ||
        CampaignDeleted():
      reloadUserScope(ref);
    default:
      break;
  }
}

void reloadUserScope(Ref ref) {
  ref.invalidate(myInvitationsControllerProvider);
  ref.invalidate(campaignsControllerProvider);
  ref.invalidate(mySessionsControllerProvider);
}

class CampaignRefresher {
  CampaignRefresher(this.ref, this.campaignId);

  final Ref ref;
  final String campaignId;

  bool servedOffline() => ref
      .read(staleDataProvider)
      .keys
      .any((key) => '${key.split('?').first}/'.contains('/campaigns/$campaignId/'));

  void handle(CampaignEvent event) {
    switch (event) {
      case CharacterUpdated(
        characterId: final String characterId,
        delta: final CharacterDelta delta,
      ):
        applyCharacterDelta(ref, campaignId, characterId, delta);
      case CharacterUpdated(:final characterId):
        _refreshCharacters(characterId);
      case ShopUpdated(:final entityId):
        ref.invalidate(shopsControllerProvider(campaignId));
        entityId == null
            ? ref.invalidate(shopControllerProvider)
            : ref.invalidate(shopControllerProvider(entityId));
        ref.invalidate(transactionsControllerProvider(campaignId));
      case PartyStashUpdated():
        ref.invalidate(stashControllerProvider(campaignId));
        ref.invalidate(transactionsControllerProvider(campaignId));
      case ChangeRequestUpdated(:final characterId):
        ref.invalidate(changeRequestsControllerProvider);
        _refreshCharacters(characterId);
      case ChangeRequestResolved(:final characterId):
        ref.invalidate(changeRequestsControllerProvider);
        _refreshCharacters(characterId);
      case InvitationReceived():
        ref.invalidate(myInvitationsControllerProvider);
      case MembersUpdated():
        ref.invalidate(campaignInvitationsProvider(campaignId));
        ref.invalidate(myInvitationsControllerProvider);
        unawaited(_reloadDetail());
      case MessageReceived() || MessageRead():
        ref.invalidate(messagesControllerProvider(campaignId));
        ref.invalidate(unreadMessagesCountProvider(campaignId));
      case SessionUpdated(:final entityId):
        _refreshSessions(entityId);
      case RestRequestUpdated(:final characterId):
        ref.invalidate(restRequestsControllerProvider(campaignId));
        _refreshCharacters(characterId);
      case MembershipRemoved() || CampaignDeleted():
        ref.invalidate(campaignsControllerProvider);
        ref.invalidate(mySessionsControllerProvider);
      case CampaignUpdated():
        unawaited(_reloadDetail());
        ref.invalidate(stashControllerProvider(campaignId));
        _refreshContentPacks();
      case MapUpdated():
        refreshMaps();
      case MapFogUpdated(:final entityId):
        ref.invalidate(mapsControllerProvider(campaignId));
        entityId == null
            ? ref.invalidate(mapDetailControllerProvider)
            : ref.invalidate(mapDetailControllerProvider(entityId));
      case ActivityLogged(:final entityId):
        ref.invalidate(activityHistoryProvider(campaignId));
        final outcomes = ref.read(campaignSystemUiProvider(campaignId)).rollOutcomes;
        unawaited(ref.read(dmFeedProvider.notifier).onActivity(campaignId, entityId, outcomes));
      case LoreUpdated(:final entityId):
        ref.invalidate(loreControllerProvider(campaignId));
        entityId == null
            ? ref.invalidate(loreEntryControllerProvider)
            : ref.invalidate(loreEntryControllerProvider(entityId));
      case LibraryUpdated():
        ref.invalidate(campaignLibraryControllerProvider(campaignId));
        ref.invalidate(libraryControllerProvider);
      case SyncGap():
        refreshAll();
      case UnknownCampaignEvent():
        ref.read(campaignSystemUiProvider(campaignId)).onRealtimeEvent(ref, event);
    }
  }

  Future<void> _reloadDetail() async {
    if (!ref.exists(campaignDetailControllerProvider(campaignId))) return;
    final detail = ref.read(campaignDetailControllerProvider(campaignId).notifier);
    final roleChanged = await detail.reload().catchError((Object _) => false);
    if (roleChanged) refreshAll();
  }

  void _refreshCampaign() {
    if (ref.exists(campaignDetailControllerProvider(campaignId))) {
      final reload = ref.read(campaignDetailControllerProvider(campaignId).notifier).reload();
      unawaited(reload.catchError((Object _) => false));
    }
    ref.invalidate(campaignInvitationsProvider(campaignId));
    ref.invalidate(myInvitationsControllerProvider);
    ref.invalidate(campaignsControllerProvider);
  }

  void _refreshContentPacks() {
    ref.invalidate(campaignContentPacksControllerProvider(campaignId));
    ref.read(campaignCatalogRevisionProvider(campaignId).notifier).bump();
    _refreshCharacters(null);
  }

  void refreshMaps() {
    ref.invalidate(mapsControllerProvider(campaignId));
    ref.invalidate(mapDetailControllerProvider);
  }

  void _refreshCharacters(String? characterId) =>
      refreshCampaignCharacters(ref, campaignId, characterId);

  void _refreshSessions(String? sessionId) {
    ref.invalidate(sessionsControllerProvider(campaignId));
    sessionId == null
        ? ref.invalidate(sessionControllerProvider)
        : ref.invalidate(sessionControllerProvider(sessionId));
    ref.invalidate(journalControllerProvider(campaignId));
    ref.invalidate(mySessionsControllerProvider);
  }

  void refreshAll() {
    _refreshCampaign();
    _refreshCharacters(null);
    ref.invalidate(restRequestsControllerProvider(campaignId));
    ref.invalidate(shopsControllerProvider(campaignId));
    ref.invalidate(shopControllerProvider);
    ref.invalidate(stashControllerProvider(campaignId));
    ref.invalidate(transactionsControllerProvider(campaignId));
    ref.invalidate(changeRequestsControllerProvider);
    ref.invalidate(messagesControllerProvider(campaignId));
    ref.invalidate(unreadMessagesCountProvider(campaignId));
    _refreshSessions(null);
    refreshMaps();
    ref.invalidate(loreControllerProvider(campaignId));
    ref.invalidate(loreEntryControllerProvider);
    ref.invalidate(campaignLibraryControllerProvider(campaignId));
    ref.invalidate(campaignContentPacksControllerProvider(campaignId));
    ref.read(campaignCatalogRevisionProvider(campaignId).notifier).bump();
    ref.invalidate(activityHistoryProvider(campaignId));
    ref.read(campaignSystemUiProvider(campaignId)).onRealtimeRefresh(ref, campaignId);
  }
}
