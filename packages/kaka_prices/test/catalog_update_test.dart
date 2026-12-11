import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kaka_prices/kaka_prices.dart';
import 'package:test/test.dart';

void main() {
  final bundledJson = File('assets/price_sources.v1.json').readAsStringSync();
  final bundled = PriceCatalog.parseStrict(bundledJson);

  String withVersion(String v, {bool enable = false}) {
    final j = jsonDecode(bundledJson) as Map<String, Object?>;
    j['catalog_version'] = v;
    if (enable) {
      final s = (j['sources'] as List).cast<Map<String, Object?>>().firstWhere((s) => s['kind'] != 'manual');
      s['enabled_by_default'] = true;
    }
    return jsonEncode(j);
  }

  test('versions compare numerically by segment', () {
    expect(PriceCatalogUpdater.compareVersions('2026.11.05-10', '2026.11.05-9'), greaterThan(0));
    expect(PriceCatalogUpdater.compareVersions('2026.11.05-1', '2026.11.05-1'), 0);
    expect(PriceCatalogUpdater.compareVersions('2026.12.01', '2026.11.30-3'), greaterThan(0));
  });

  test('a newer valid catalog is accepted; same or older is up to date', () {
    final newer = PriceCatalogUpdater.accept(bundled, withVersion('2099.01.01-1'));
    expect(newer.upToDate, isFalse);
    expect(newer.catalog.catalogVersion, '2099.01.01-1');
    expect(PriceCatalogUpdater.accept(bundled, bundledJson).upToDate, isTrue);
    expect(PriceCatalogUpdater.accept(bundled, withVersion('2000.01.01')).upToDate, isTrue);
  });

  test('invalid JSON or sources enabled by default are refused', () {
    expect(() => PriceCatalogUpdater.accept(bundled, '{"schema_version": 1}'), throwsFormatException);
    expect(() => PriceCatalogUpdater.accept(bundled, 'not json'), throwsFormatException);
    expect(() => PriceCatalogUpdater.accept(bundled, withVersion('2099.1', enable: true)), throwsFormatException);
  });

  test('user sources stay on top of a downloaded catalog', () {
    final next = PriceCatalogUpdater.accept(bundled, withVersion('2099.01.01-1')).catalog;
    final id = next.sources.first.id;
    final mine = PriceCatalog.parse(PriceCatalog.exportSource(next.sources.first)).sources.single;
    final merged = next.mergeUser([mine]);
    expect(merged.byId(id)!.builtin, isFalse);
  });

  test('check sends a plain GET and reports HTTP errors', () async {
    http.Request? seen;
    final ok = PriceCatalogUpdater(
      client: MockClient((r) async {
        seen = r;
        return http.Response.bytes(utf8.encode(withVersion('2099.01.01-1')), 200);
      }),
    );
    final r = await ok.check(bundled);
    expect(r.upToDate, isFalse);
    expect(seen!.method, 'GET');
    expect(seen!.url.query, isEmpty);
    final bad = PriceCatalogUpdater(client: MockClient((_) async => http.Response('nope', 404)));
    await expectLater(bad.check(bundled), throwsA(isA<CatalogUpdateException>()));
  });
}
