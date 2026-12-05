import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';
import 'package:opentrpg_core/features/sessions/data/models.dart';

import 'fakes.dart';
import 'session_fakes.dart';

class CountingHomeCampaigns extends FakeCampaignsRepository {
  CountingHomeCampaigns() : super(campaigns: [makeCampaign()]);

  int lists = 0;
  int invitationReads = 0;

  int get reads => lists + invitationReads;

  @override
  Future<List<CampaignSummary>> list() {
    lists++;
    return super.list();
  }

  @override
  Future<List<MyInvitation>> myInvitations() {
    invitationReads++;
    return super.myInvitations();
  }
}

class CountingHomeSessions extends FakeSessionsRepository {
  int reads = 0;

  @override
  Future<List<Session>> mySessions({DateTime? from, DateTime? to}) {
    reads++;
    return super.mySessions(from: from, to: to);
  }
}
