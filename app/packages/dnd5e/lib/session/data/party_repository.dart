import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:opentrpg_core/core/cache/cached_result.dart';
import 'package:opentrpg_core/core/network/api_client.dart';

import '../../characters/models.dart' show DamageOutcome;
import '../level_grant.dart';
import '../party_models.dart';

class PartyRepository {
  PartyRepository(this._client);

  final ApiClient _client;

  static String partyPath(String campaignId) => '/api/v1/systems/dnd5e/campaigns/$campaignId/party';

  static List<PartyMember> _parse(Object? json) =>
      parseList(PartyMember.fromJson)((json as Map<String, dynamic>)['characters']);

  Future<void> rememberParty(String campaignId, List<PartyMember> members) =>
      _client.storeCached(partyPath(campaignId), {
        'characters': [for (final m in members) m.raw],
      });

  Future<List<PartyMember>> party(String campaignId) async =>
      (await _client.getCached(partyPath(campaignId), parse: _parse)).data;

  Future<List<PartyMember>> rest(
    String campaignId,
    PartyRestKind kind, {
    List<String>? characterIds,
  }) async {
    final body = await _client.writeThrough(
      _client.dio.post<Map<String, dynamic>>(
        '${partyPath(campaignId)}/rest',
        data: {'kind': kind.apiValue, 'characterIds': ?characterIds},
      ),
      partyPath(campaignId),
    );
    return _parse(body);
  }

  Future<List<PartyMember>> newDay(String campaignId, {List<String>? characterIds}) async {
    final body = await _client.writeThrough(
      _client.dio.post<Map<String, dynamic>>(
        '${partyPath(campaignId)}/new-day',
        data: {'characterIds': ?characterIds},
      ),
      partyPath(campaignId),
    );
    return _parse(body);
  }

  Future<List<LevelGrant>> levelGrants(String campaignId, {int? limit}) async =>
      (await _client.getCached(
        '${partyPath(campaignId)}/level-grants',
        query: {'limit': limit},
        parse: parseList(LevelGrant.fromJson),
      )).data;

  Future<List<PartyMember>> grantLevel(String campaignId, {List<String>? characterIds}) async {
    final body = await _client.writeThrough(
      _client.dio.post<Map<String, dynamic>>(
        '${partyPath(campaignId)}/grant-level',
        data: {'characterIds': ?characterIds},
      ),
      partyPath(campaignId),
    );
    return _parse(body);
  }

  Future<List<PartyMember>> revokeLevel(String campaignId, {List<String>? characterIds}) async {
    final body = await _client.writeThrough(
      _client.dio.delete<Map<String, dynamic>>(
        '${partyPath(campaignId)}/grant-level',
        data: {'characterIds': ?characterIds},
      ),
      partyPath(campaignId),
    );
    return _parse(body);
  }

  Future<PartyAdjustResult> adjust(String campaignId, List<PartyAdjustment> adjustments) async {
    final body = await _client.writeThrough(
      _client.dio.post<Map<String, dynamic>>(
        '${partyPath(campaignId)}/adjust',
        data: [for (final a in adjustments) a.toJson()],
      ),
      partyPath(campaignId),
    );
    final damage = body['damage'];
    return PartyAdjustResult(
      members: _parse(body),
      damage: [
        if (damage is List)
          for (final d in damage)
            if (d is Map) DamageOutcome.fromJson(Map<String, dynamic>.from(d)),
      ],
    );
  }
}

final partyRepositoryProvider = Provider<PartyRepository>(
  (ref) => PartyRepository(ref.watch(apiClientProvider)),
);
