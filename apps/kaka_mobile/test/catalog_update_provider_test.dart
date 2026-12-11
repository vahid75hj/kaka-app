import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_prices/kaka_prices.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a downloaded list is used only when opted in; user sources stay on top', () async {
    final db = KakaDatabase.inMemory();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(AppSettings.defaultsFor('en').copyWith(onboarded: true)),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final bundledJson = await rootBundle.loadString('packages/kaka_prices/assets/price_sources.v1.json');
    final j = jsonDecode(bundledJson) as Map<String, Object?>;
    j['catalog_version'] = '2099.01.01-1';
    final store = container.read(priceCatalogStoreProvider);
    await store.saveRemote(jsonEncode(j));

    // Keep the streams alive while reading.
    container.listen(priceCatalogOptInProvider, (_, _) {});
    container.listen(priceCatalogRemoteProvider, (_, _) {});
    container.listen(userPriceSourcesProvider, (_, _) {});
    Future<PriceCatalog> read() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return container.read(priceCatalogProvider.future);
    }

    expect((await read()).catalogVersion, isNot('2099.01.01-1'), reason: 'off by default');
    await store.setOptIn(true);
    expect((await read()).catalogVersion, '2099.01.01-1');

    final first = (await read()).sources.firstWhere((s) => s.kind != PriceSourceKind.manual);
    await container.read(userPriceSourceStoreProvider).save(first.id, PriceCatalog.exportSource(first));
    expect((await read()).byId(first.id)!.builtin, isFalse, reason: 'user copy wins');

    await store.clearRemote();
    expect((await read()).catalogVersion, isNot('2099.01.01-1'));
  });
}
