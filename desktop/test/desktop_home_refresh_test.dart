import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/network/connectivity.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/home_fakes.dart';

void main() {
  testWidgets('the sidebar reloads invitations and campaigns when the app resumes', (tester) async {
    final campaigns = CountingHomeCampaigns();
    final resumes = StreamController<void>.broadcast();
    addTearDown(resumes.close);
    await pumpRealApp(
      tester,
      location: '/campaigns/c1',
      size: const Size(1400, 900),
      desktop: true,
      fakes: AppFakes(campaigns: campaigns),
      overrides: [appResumedAfterBackgroundProvider.overrideWithValue(resumes.stream)],
    );
    final lists = campaigns.lists;
    final invitations = campaigns.invitationReads;

    resumes.add(null);
    await tester.pumpAndSettle();

    expect(campaigns.lists, greaterThan(lists));
    expect(campaigns.invitationReads, greaterThan(invitations));
  });
}
