import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';
import 'package:opentrpg_core/features/campaigns/domain/campaign_models.dart';

import 'helpers/app_pump.dart';
import 'helpers/character_fakes.dart';
import 'helpers/content_fakes.dart';
import 'helpers/fakes.dart';

Future<void> _loadFonts() async {
  for (final (family, file) in [
    ('AtkinsonHyperlegibleNext', 'AtkinsonHyperlegibleNext.ttf'),
    ('SourceSans3', 'SourceSans3.ttf'),
  ]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

Future<void> _pumpStatus(WidgetTester tester, AppStyleKind kind, CampaignRole role) async {
  await pumpRealApp(
    tester,
    location: '/characters/ch1',
    size: const Size(412, 915),
    theme: AppTheme.dark(style: AppStyle(kind: kind)),
    fakes: AppFakes(
      campaigns: FakeCampaignsRepository(campaigns: [makeCampaign(myRole: role)]),
      characters: FakeCharactersRepository(
        characters: [makeCharacterJson(status: 'Active', inspirationMax: 3)],
      ),
    ),
    overrides: [fakeImageLoaderOverride()],
  );
  await tester.tap(find.byKey(const Key('tab-combat')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('combat-tab-status')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  for (final kind in AppStyleKind.values) {
    for (final (role, keys) in [
      (CampaignRole.dm, ['inspiration-minus', 'inspiration-plus']),
      (CampaignRole.player, ['inspiration-spend']),
    ]) {
      testWidgets('in ${kind.name} the ${role.name} inspiration controls are one row of 48 dp', (
        tester,
      ) async {
        await _pumpStatus(tester, kind, role);
        final tile = find.byKey(const Key('combat-inspiration'));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        final rects = [for (final k in keys) tester.getRect(find.byKey(Key(k)))];
        expect({for (final r in rects) r.center.dy.round()}.length, 1);
        for (final r in rects) {
          expect(r.width, greaterThanOrEqualTo(48));
          expect(r.height, greaterThanOrEqualTo(48));
          expect(tester.getRect(tile).contains(r.center), isTrue);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final kind in AppStyleKind.values) {
    testWidgets('in ${kind.name} the initiative tile is centred and its corner rolls', (
      tester,
    ) async {
      await _pumpStatus(tester, kind, CampaignRole.player);
      double offset(String tile, String text) =>
          tester
              .getCenter(find.descendant(of: find.byKey(Key(tile)), matching: find.text(text)))
              .dx -
          tester.getCenter(find.byKey(Key(tile))).dx;
      expect(offset('combat-ac', '17').abs(), lessThan(1));
      expect(offset('combat-initiative', '+2').abs(), lessThan(1));
      expect(offset('combat-initiative', 'Initiative').abs(), lessThan(1));
      final roll = tester.getRect(find.byKey(const Key('roll-initiative')));
      expect(roll.width, greaterThanOrEqualTo(48));
      expect(roll.height, greaterThanOrEqualTo(48));
      await tester.tap(find.byKey(const Key('roll-initiative')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dice-result-total')), findsOneWidget);
    });
  }
}
