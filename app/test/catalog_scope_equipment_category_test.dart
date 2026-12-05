import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/core/catalog/catalog_sources.dart';
import 'package:opentrpg_dnd5e/catalog/data/catalog_providers.dart';
import 'package:opentrpg_dnd5e/catalog/data/catalog_repository.dart';
import 'package:opentrpg_dnd5e/catalog/data/models.dart';

import 'helpers/catalog_fakes.dart';

class _CountingCatalog extends FakeCatalogRepository {
  _CountingCatalog()
    : super(
        equipmentCategories: const {
          'simple-weapons': EquipmentCategory(index: 'simple-weapons', name: 'Simple Weapons'),
        },
      );

  int calls = 0;

  @override
  Future<EquipmentCategory> equipmentCategory(String index, {String? campaignId}) {
    calls++;
    return super.equipmentCategory(index, campaignId: campaignId);
  }
}

void main() {
  test('the equipment category follows the pack set of its campaign', () async {
    final catalog = _CountingCatalog();
    final container = ProviderContainer(
      overrides: [catalogRepositoryProvider.overrideWithValue(catalog)],
    );
    addTearDown(container.dispose);
    final provider = equipmentCategoryProvider((index: 'simple-weapons', campaignId: 'c1'));
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    expect(catalog.calls, 1);

    container.read(campaignCatalogRevisionProvider('c1').notifier).bump();
    await container.read(provider.future);
    expect(catalog.calls, 2);

    container.read(catalogRevisionProvider.notifier).bump();
    await container.read(provider.future);
    expect(catalog.calls, 3);
  });
}
