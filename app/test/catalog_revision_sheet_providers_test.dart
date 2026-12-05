import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/catalog/catalog_sources.dart';
import 'package:opentrpg_dnd5e/catalog/data/catalog_providers.dart';
import 'package:opentrpg_dnd5e/catalog/data/catalog_repository.dart';
import 'package:opentrpg_dnd5e/catalog/data/spell_detail.dart';
import 'package:opentrpg_dnd5e/characters/controller/spell_info.dart';
import 'package:opentrpg_dnd5e/characters/ui/combat/companion_picker_page.dart';

import 'helpers/catalog_fakes.dart';

Future<void> _expectReloadOnImport(FutureProvider<Object?> provider) async {
  final container = ProviderContainer(
    overrides: [
      catalogRepositoryProvider.overrideWithValue(
        FakeCatalogRepository(
          spellDetails: const {'bless': SpellDetail(index: 'bless', name: 'Bless', level: 1)},
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  expect(container.read(provider).isLoading, isFalse);

  container.read(catalogRevisionProvider.notifier).bump();

  expect(container.read(provider).isLoading, isTrue);
  await container.read(provider.future);
}

void main() {
  group('a pack import reloads what the sheet shows from the catalog', () {
    test('spell names', () => _expectReloadOnImport(spellInfoProvider('bless')));
    test('spell details', () => _expectReloadOnImport(spellDetailProvider('bless')));
    test('roll tables', () => _expectReloadOnImport(rollTablesProvider(null)));
    test(
      'companion candidates',
      () => _expectReloadOnImport(companionCandidatesProvider((maxCr: 0.25, type: 'beast'))),
    );
  });
}
