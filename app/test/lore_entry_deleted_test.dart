import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_core/features/lore/data/lore_controllers.dart';
import 'package:opentrpg_core/features/lore/data/lore_repository.dart';

import 'helpers/content_fakes_lore.dart';

void main() {
  test('deleting a lore entry drops what was loaded for it', () async {
    final lore = FakeLoreRepository(
      entries: [
        makeLore(),
        makeLore(id: 'l2', title: 'Aldea', parentId: 'l1'),
      ],
      isDm: true,
    );
    final container = ProviderContainer(
      overrides: [loreRepositoryProvider.overrideWithValue(lore)],
    );
    addTearDown(container.dispose);
    final entry = loreEntryControllerProvider('l1');
    final child = loreEntryControllerProvider('l2');
    container.listen(entry, (_, _) {});
    final childReloads = <bool>[];
    container.listen(child, (_, next) => childReloads.add(next.isLoading));
    container.listen(loreControllerProvider('c1'), (_, _) {});
    await container.read(child.future);
    await container.read(entry.future);
    await container.read(loreControllerProvider('c1').future);
    childReloads.clear();

    await container.read(loreControllerProvider('c1').notifier).delete('l1');
    await expectLater(container.read(entry.future), throwsA(anything));
    await container.read(child.future);
    expect(childReloads, contains(isTrue));
  });
}
