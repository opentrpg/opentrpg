import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/campaigns_helpers.dart';
import 'helpers/fakes.dart';

Finder _inside(String card, String row) =>
    find.descendant(of: find.byKey(Key(card)), matching: find.byKey(Key(row)));

Future<void> _show(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  group('campaign settings actions', () {
    testWidgets('the pencil in the app bar opens the edit dialog', (tester) async {
      await pumpCampaignDetail(tester, FakeCampaignsRepository(campaigns: [makeCampaign()]));

      final pencil = find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const Key('campaign-edit')),
      );
      expect(pencil, findsOneWidget);
      expect(find.byTooltip('Edit'), findsOneWidget);
      await tester.tap(pencil);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campaign-name')), findsOneWidget);
    });

    testWidgets('the documents row sits in the Content and rules card', (tester) async {
      await pumpCampaignDetail(tester, FakeCampaignsRepository(campaigns: [makeCampaign()]));

      await _show(tester, 'campaign-documents');
      expect(_inside('campaign-packs', 'campaign-documents'), findsOneWidget);
      expect(_inside('campaign-packs', 'campaign-packs-compendium'), findsOneWidget);
    });

    testWidgets('export and transfer are rows of the Campaign card', (tester) async {
      await pumpCampaignDetail(tester, FakeCampaignsRepository(campaigns: [makeCampaign()]));

      await _show(tester, 'campaign-manage');
      expect(_inside('campaign-manage', 'campaign-export'), findsOneWidget);
      expect(_inside('campaign-manage', 'campaign-transfer'), findsOneWidget);
      expect(find.text('Download a copy of the campaign to keep or move it.'), findsOneWidget);
      expect(find.text('Give the campaign to another member.'), findsOneWidget);
      expect(_inside('campaign-manage', 'campaign-delete'), findsNothing);
    });

    testWidgets('delete is alone in the last card and still confirms', (tester) async {
      final repository = FakeCampaignsRepository(campaigns: [makeCampaign()]);
      await pumpCampaignDetail(tester, repository);

      await _show(tester, 'campaign-danger');
      final card = find.byKey(const Key('campaign-danger'));
      expect(find.descendant(of: card, matching: find.byType(ListTile)), findsOneWidget);
      expect(_inside('campaign-danger', 'campaign-delete'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);
      expect(
        tester.getTopLeft(card).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('campaign-manage'))).dy),
      );

      await tester.tap(find.byKey(const Key('campaign-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm-action')), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.campaigns, hasLength(1));
    });

    testWidgets('a DM without ownership keeps edit, documents and leave', (tester) async {
      await pumpCampaignDetail(
        tester,
        FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.dm)]),
      );

      expect(find.byKey(const Key('campaign-edit')), findsOneWidget);
      await _show(tester, 'campaign-documents');
      expect(_inside('campaign-packs', 'campaign-documents'), findsOneWidget);
      await _show(tester, 'campaign-manage');
      expect(_inside('campaign-manage', 'campaign-leave'), findsOneWidget);
      expect(find.byKey(const Key('campaign-export')), findsNothing);
      expect(find.byKey(const Key('campaign-transfer')), findsNothing);
      expect(find.byKey(const Key('campaign-danger')), findsNothing);
      expect(find.byKey(const Key('campaign-delete')), findsNothing);
    });

    testWidgets('a player keeps the documents link and leave, without edit', (tester) async {
      await pumpCampaignDetail(
        tester,
        FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.player)]),
      );

      expect(find.byKey(const Key('campaign-edit')), findsNothing);
      expect(find.byKey(const Key('campaign-packs')), findsNothing);
      await _show(tester, 'campaign-documents');
      await _show(tester, 'campaign-leave');
    });
  });
}
