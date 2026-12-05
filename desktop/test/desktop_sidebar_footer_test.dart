import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import '../../app/test/helpers/app_pump.dart';
import '../../app/test/helpers/fakes.dart';

const _heights = [600.0, 720.0, 900.0];

Future<void> _pump(WidgetTester tester, double height, String location) => pumpRealApp(
  tester,
  location: location,
  size: Size(1600, height),
  desktop: true,
  fakes: AppFakes(
    campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: CampaignRole.owner)]),
  ),
);

Finder get _list => find
    .descendant(of: find.byKey(const Key('desktop-sidebar')), matching: find.byType(Scrollable))
    .first;

Finder _nav(String key) => find.byKey(Key('desktop-nav-$key'));

void _expectAboveFooter(WidgetTester tester, String key, double height) {
  final entry = tester.getRect(_nav(key));
  final list = tester.getRect(_list);
  final reason = '$key at $height';
  expect(entry.top, greaterThanOrEqualTo(list.top), reason: reason);
  expect(entry.bottom, lessThanOrEqualTo(list.bottom), reason: reason);
  for (final footer in ['profile', 'fold']) {
    final rect = tester.getRect(_nav(footer));
    expect(entry.overlaps(rect), isFalse, reason: '$reason over $footer');
    expect(entry.bottom, lessThanOrEqualTo(rect.top), reason: '$reason over $footer');
  }
}

String _tab(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('desktop-tab-label-0'))).data!;

void main() {
  for (final height in _heights) {
    testWidgets('at ${height.toInt()} px the last entry scrolls fully above the footer', (
      tester,
    ) async {
      await _pump(tester, height, '/campaigns/c1/dm');

      await tester.drag(_list, const Offset(0, -2000));
      await tester.pumpAndSettle();
      _expectAboveFooter(tester, 'members', height);
      _expectAboveFooter(tester, 'settings', height);

      await tester.tap(_nav('settings'));
      await tester.pumpAndSettle();
      expect(_tab(tester), 'Settings');
      _expectAboveFooter(tester, 'settings', height);
    });

    testWidgets('at ${height.toInt()} px a selected last entry is scrolled into view', (
      tester,
    ) async {
      await _pump(tester, height, '/campaigns/c1/general/settings');

      expect(_tab(tester), 'Settings');
      _expectAboveFooter(tester, 'settings', height);
    });
  }

  testWidgets('folded at 600 px the selected last entry stays above the footer', (tester) async {
    await _pump(tester, 600, '/campaigns/c1/general/settings');

    await tester.tap(_nav('fold'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('desktop-sidebar'))).width, 64);
    await tester.drag(_list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    _expectAboveFooter(tester, 'settings', 600);
  });
}
