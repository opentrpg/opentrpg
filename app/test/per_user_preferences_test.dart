import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentrpg_core/core/auth/auth_controller.dart';
import 'package:opentrpg_core/core/auth/auth_state.dart';
import 'package:opentrpg_core/core/files/file_transfer.dart';
import 'package:opentrpg_core/core/storage/local_preferences.dart';
import 'package:opentrpg_core/core/theme/app_theme.dart';
import 'package:opentrpg_core/features/dice/data/dice_controller.dart';
import 'package:opentrpg_core/features/dice/domain/dice_expression.dart';
import 'package:opentrpg_core/features/library/data/library_controllers.dart';
import 'package:opentrpg_core/features/library/data/library_repository.dart';
import 'package:opentrpg_core/features/session/data/todo_state.dart';
import 'package:opentrpg_dnd5e/characters/data/level_up/level_up_draft.dart';
import 'package:opentrpg_dnd5e/encounter/ui/projector_images_window.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/content_fakes_library.dart';
import 'helpers/dice_helpers.dart';
import 'helpers/fakes.dart';

final _library = FakeLibraryRepository(documents: [makeDocument(title: 'Notas de Ana')]);

List<Override> _as(SharedPreferences prefs, String userId) => [
  localPreferencesProvider.overrideWithValue(prefs),
  authControllerProvider.overrideWith(
    () => FixedAuthController(AuthSignedIn(makeUser(id: userId, email: '$userId@example.com'))),
  ),
  libraryRepositoryProvider.overrideWithValue(_library),
];

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    _library.error = null;
  });

  ProviderContainer signedIn(String userId) {
    final container = ProviderContainer(overrides: _as(prefs, userId));
    addTearDown(container.dispose);
    return container;
  }

  test('dice history, To do seen marks and level-up drafts belong to the user', () async {
    final ana = signedIn('user-a');
    ana
        .read(diceControllerProvider.notifier)
        .record(DiceExpression.parse('1d20').roll(SequenceRandom.always(3)));
    ana.read(diceControllerProvider.notifier).toggleFavorite('2d6');
    ana.read(todoSeenProvider('c1').notifier).markSeen('message:m1');
    ana.read(levelUpDraftProvider('ch1').notifier).save(const LevelUpDraft(targetLevel: 4));
    await Future<void>.delayed(Duration.zero);

    final bruno = signedIn('user-b');
    expect(bruno.read(diceControllerProvider).history, isEmpty);
    expect(bruno.read(diceControllerProvider).favorites, isEmpty);
    expect(bruno.read(todoSeenProvider('c1')), isEmpty);
    expect(bruno.read(levelUpDraftProvider('ch1')), isNull);

    final again = signedIn('user-a');
    expect(again.read(diceControllerProvider).history, hasLength(1));
    expect(again.read(diceControllerProvider).favorites, ['2d6']);
    expect(again.read(todoSeenProvider('c1')), {'message:m1'});
    expect(again.read(levelUpDraftProvider('ch1'))?.targetLevel, 4);
  });

  test('offline, the library list of another user is never shown', () async {
    final ana = signedIn('user-a');
    expect((await ana.read(libraryControllerProvider.future)).documents, hasLength(1));

    _library.error = DioException.connectionError(
      requestOptions: RequestOptions(path: '/library'),
      reason: 'no network',
    );
    final bruno = signedIn('user-b');
    await expectLater(bruno.read(libraryControllerProvider.future), throwsA(isA<DioException>()));

    final again = signedIn('user-a');
    expect((await again.read(libraryControllerProvider.future)).offline, isTrue);
  });

  testWidgets('the projector images of one DM are not listed for another', (tester) async {
    Widget app(String userId) => ProviderScope(
      key: ValueKey(userId),
      overrides: [
        ..._as(prefs, userId),
        localFilePickerProvider.overrideWithValue(
          ({List<String>? extensions}) async =>
              (path: '/fotos/dragon_rojo.png', name: 'dragon_rojo.png'),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: ProjectorImagesWindow(campaignId: 'c1')),
      ),
    );
    await tester.pumpWidget(app('user-a'));
    await tester.tap(find.byKey(const Key('projector-images-add')));
    await tester.pumpAndSettle();
    expect(find.text('dragon rojo'), findsOneWidget);

    await tester.pumpWidget(app('user-b'));
    await tester.pumpAndSettle();
    expect(find.text('dragon rojo'), findsNothing);

    await tester.pumpWidget(app('user-a'));
    await tester.pumpAndSettle();
    expect(find.text('dragon rojo'), findsOneWidget);
  });
}
