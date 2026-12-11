import 'dart:convert';

import 'package:http/http.dart' as http;

import 'catalog.dart';

/// Result of a manual "check for updates" of the shared price-source list.
class CatalogUpdateResult {
  const CatalogUpdateResult.updated(this.catalog, this.json) : upToDate = false;
  const CatalogUpdateResult.upToDate(this.catalog) : json = null, upToDate = true;

  final PriceCatalog catalog;

  /// Raw JSON to store when [upToDate] is false.
  final String? json;
  final bool upToDate;
}

/// Opt-in, user-triggered download of the community price-source catalog.
///
/// Sends a plain GET with no parameters (nothing about the user or holdings),
/// accepts only a catalog that passes the same strict validation as the bundled
/// one, and never touches user sources (they are merged on top afterwards).
/// Every downloaded source still starts disabled until the user turns it on.
class PriceCatalogUpdater {
  PriceCatalogUpdater({http.Client? client, Uri? url}) : _http = client ?? http.Client(), url = url ?? defaultUrl;

  static final defaultUrl = Uri.parse(
    'https://raw.githubusercontent.com/vahid75hj/kaka-app/main/packages/kaka_prices/assets/price_sources.v1.json',
  );

  final http.Client _http;
  final Uri url;

  void close() => _http.close();

  /// Fetches and validates; [current] is the catalog in use now.
  /// Throws [FormatException] for an invalid catalog and [CatalogUpdateException] for HTTP errors.
  Future<CatalogUpdateResult> check(PriceCatalog current) async {
    final res = await _http.get(url, headers: const {'Accept': 'application/json'});
    if (res.statusCode != 200) throw CatalogUpdateException('HTTP ${res.statusCode}');
    final body = utf8.decode(res.bodyBytes);
    if (body.length > 1 << 20) throw const FormatException('catalog too large');
    return accept(current, body);
  }

  /// Pure part of [check]: validate [body] and decide whether it is newer.
  static CatalogUpdateResult accept(PriceCatalog current, String body) {
    final next = PriceCatalog.parseStrict(body, builtin: true);
    final enabledByDefault = next.sources.where((s) => s.enabledByDefault && s.kind != PriceSourceKind.manual);
    if (enabledByDefault.isNotEmpty) {
      throw const FormatException('downloaded sources must be off by default');
    }
    if (compareVersions(next.catalogVersion, current.catalogVersion) <= 0) {
      return CatalogUpdateResult.upToDate(current);
    }
    return CatalogUpdateResult.updated(next, body);
  }

  /// Compares `2026.11.05-1`-style versions segment by segment (numbers numerically).
  static int compareVersions(String a, String b) {
    final pa = a.split(RegExp(r'[.\-]')), pb = b.split(RegExp(r'[.\-]'));
    for (var i = 0; i < pa.length || i < pb.length; i++) {
      final x = i < pa.length ? pa[i] : '0', y = i < pb.length ? pb[i] : '0';
      final nx = int.tryParse(x), ny = int.tryParse(y);
      final c = nx != null && ny != null ? nx.compareTo(ny) : x.compareTo(y);
      if (c != 0) return c;
    }
    return 0;
  }
}

class CatalogUpdateException implements Exception {
  const CatalogUpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}
