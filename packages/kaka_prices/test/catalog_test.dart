import 'dart:io';

import 'package:kaka_prices/kaka_prices.dart';
import 'package:test/test.dart';

void main() {
  final bundled = File('assets/price_sources.v1.json').readAsStringSync();

  test('bundled catalog validates', () {
    final c = PriceCatalog.parseStrict(bundled, builtin: true);
    expect(c.sources.length, greaterThanOrEqualTo(5));
    expect(c.sources.every((s) => s.id != 'manual' ? s.enabledByDefault == false : true), isTrue);
    expect(c.byId('coingecko_simple')?.kind, PriceSourceKind.httpJson);
    expect(c.byId('tgju_html_metals')?.kind, PriceSourceKind.httpHtml);
    expect(c.byId('manual')?.kind, PriceSourceKind.manual);
  });

  test('bad catalog is rejected', () {
    expect(() => PriceCatalog.parseStrict('{"schema_version":99,"sources":[]}'), throwsFormatException);
    expect(
      () => PriceCatalog.parseStrict(
        '{"schema_version":1,"catalog_version":"x","sources":[{"id":"x","kind":"http_json","name":{"en":"x","fa":"x"},"classes":[]}]}',
      ),
      throwsFormatException,
    );
  });

  test('import skips unknown kinds and round-trips export', () {
    final exported = PriceCatalog.exportSource(PriceCatalog.parseStrict(bundled).byId('coingecko_simple')!);
    final imported = PriceCatalog.parse(exported);
    expect(imported.sources.single.id, 'coingecko_simple');
    expect(imported.sources.single.builtin, isFalse);

    final mixed = '''
    {"schema_version":1,"catalog_version":"x","sources":[
      {"id":"ok","kind":"http_json","name":{"en":"ok","fa":"ok"},"classes":["crypto"],"url":"https://example.com/{sym}","extract":"\$.x"},
      {"id":"future","kind":"quantum_oracle","name":{"en":"x","fa":"x"},"classes":[]}
    ]}''';
    final parsed = PriceCatalog.parse(mixed);
    expect(parsed.sources.map((s) => s.id), ['ok']);
  });

  test('validateSource explains what is missing in a user source', () {
    PriceSource src({
      String id = 'user_x',
      PriceSourceKind kind = PriceSourceKind.httpJson,
      String url = 'https://api.example.com/p?s={sym}',
      String extract = r'$.price',
      String css = '',
      String regex = '',
      String quote = 'USD',
    }) => PriceSource(
      id: id,
      kind: kind,
      nameEn: 'X',
      nameFa: 'X',
      classes: const ['crypto'],
      url: url,
      extract: extract,
      cssSelector: css,
      regex: regex,
      quoteCurrency: quote,
      builtin: false,
    );
    expect(PriceCatalog.validateSource(src()), isNull);
    expect(PriceCatalog.validateSource(src(id: 'Bad Id')), 'id');
    expect(PriceCatalog.validateSource(src(url: '')), 'url');
    expect(PriceCatalog.validateSource(src(url: 'ftp://x/{sym}')), 'url_scheme');
    expect(PriceCatalog.validateSource(src(extract: ' ')), 'extract');
    expect(PriceCatalog.validateSource(src(kind: PriceSourceKind.httpCsv, extract: '')), 'extract');
    expect(PriceCatalog.validateSource(src(kind: PriceSourceKind.httpHtml)), 'css_or_regex');
    expect(PriceCatalog.validateSource(src(kind: PriceSourceKind.httpHtml, css: 'span.price')), isNull);
    expect(PriceCatalog.validateSource(src(kind: PriceSourceKind.httpHtml, regex: '([0-9]+)')), 'regex_price_group');
    expect(PriceCatalog.validateSource(src(kind: PriceSourceKind.httpHtml, regex: '(?<price>[0-9+')), 'regex');
    expect(PriceCatalog.validateSource(src(quote: 'usd')), 'quote');
    // A valid user source round-trips through the strict parser used on save.
    final again = PriceCatalog.parseStrict(PriceCatalog.exportSource(src()), builtin: false).sources.single;
    expect((again.id, again.url, again.builtin), ('user_x', 'https://api.example.com/p?s={sym}', false));
  });

  test('slugId makes unique ids from any name', () {
    expect(PriceCatalog.slugId('My Exchange!'), 'user_my_exchange');
    expect(PriceCatalog.slugId('صرافی من'), 'user_source');
    expect(PriceCatalog.slugId('A', taken: {'user_a', 'user_a_2'}), 'user_a_3');
  });
}
