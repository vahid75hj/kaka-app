import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kaka_prices/kaka_prices.dart';

import '../../app/providers.dart';
import '../../core/l10n_x.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/kaka_colors.dart';
import 'html_price_refresh.dart';

/// Create or edit a user price source (http_json / http_csv / http_html).
/// Built-in sources open as a copy, so the bundled catalog is never changed.
/// "Test" fetches once for a symbol (HTML pages only open on this tap) and only
/// shows the parsed price; nothing is saved as a quote.
class PriceSourceEditorScreen extends ConsumerStatefulWidget {
  const PriceSourceEditorScreen({super.key, this.source, this.fetcherFactory});
  final PriceSource? source;

  /// Tests inject a fake HTTP client here.
  final PriceFetcher Function()? fetcherFactory;

  @override
  ConsumerState<PriceSourceEditorScreen> createState() => _PriceSourceEditorScreenState();
}

const _classes = ['crypto', 'metal', 'coin', 'fx', 'stock', 'fund', 'bond', 'other'];

class _PriceSourceEditorScreenState extends ConsumerState<PriceSourceEditorScreen> {
  late final _nameEn = TextEditingController(text: widget.source?.nameEn ?? '');
  late final _nameFa = TextEditingController(text: widget.source?.nameFa ?? '');
  late final _url = TextEditingController(text: widget.source?.url ?? '');
  late final _extract = TextEditingController(text: widget.source?.extract ?? '');
  late final _asOf = TextEditingController(text: widget.source?.asOfExtract ?? '');
  late final _css = TextEditingController(text: widget.source?.cssSelector ?? '');
  late final _regex = TextEditingController(text: widget.source?.regex ?? '');
  late final _attr = TextEditingController(text: widget.source?.attr ?? '');
  late final _quote = TextEditingController(text: widget.source?.quoteCurrency ?? 'USD');
  late final _notes = TextEditingController(text: widget.source?.notes ?? '');
  final _symbol = TextEditingController();
  late var _kind = widget.source == null || widget.source!.kind == PriceSourceKind.manual
      ? PriceSourceKind.httpJson
      : widget.source!.kind;
  late final _picked = {...?widget.source?.classes};
  String? _problem;
  String? _preview;
  var _testing = false;

  bool get _editingUser => widget.source != null && !widget.source!.builtin;

  @override
  void dispose() {
    for (final c in [_nameEn, _nameFa, _url, _extract, _asOf, _css, _regex, _attr, _quote, _notes, _symbol]) {
      c.dispose();
    }
    super.dispose();
  }

  PriceSource _build(String id) => PriceSource(
    id: id,
    kind: _kind,
    nameEn: _nameEn.text.trim().isEmpty ? _nameFa.text.trim() : _nameEn.text.trim(),
    nameFa: _nameFa.text.trim().isEmpty ? _nameEn.text.trim() : _nameFa.text.trim(),
    classes: _picked.toList()..sort(),
    url: _url.text.trim(),
    extract: _kind == PriceSourceKind.httpHtml ? '' : _extract.text.trim(),
    asOfExtract: _kind == PriceSourceKind.httpJson ? _asOf.text.trim() : '',
    cssSelector: _kind == PriceSourceKind.httpHtml ? _css.text.trim() : '',
    regex: _kind == PriceSourceKind.httpHtml ? _regex.text.trim() : '',
    attr: _kind == PriceSourceKind.httpHtml ? _attr.text.trim() : '',
    quoteCurrency: _quote.text.trim().toUpperCase(),
    symbolHints: widget.source?.symbolHints ?? const {},
    headers: widget.source?.headers ?? const {},
    regionNote: widget.source?.regionNote ?? '',
    notes: _notes.text.trim(),
    builtin: false,
  );

  String _id() {
    if (_editingUser) return widget.source!.id;
    final taken = {for (final s in ref.read(priceCatalogProvider).value?.sources ?? const <PriceSource>[]) s.id};
    return PriceCatalog.slugId(_nameEn.text.trim().isEmpty ? (widget.source?.id ?? '') : _nameEn.text, taken: taken);
  }

  String? _check(PriceSource s) {
    if (s.nameEn.isEmpty) return context.l10n.priceSourceErr('name');
    final p = PriceCatalog.validateSource(s);
    return p == null ? null : priceSourceProblemText(context.l10n, p);
  }

  Future<void> _test() async {
    final l = context.l10n;
    final s = _build(_id());
    final problem = _check(s);
    final sym = _symbol.text.trim();
    if (problem != null || sym.isEmpty) {
      setState(() => _problem = problem ?? l.priceSourceTestNeedsSymbol);
      return;
    }
    setState(() {
      _problem = null;
      _preview = null;
      _testing = true;
    });
    final fetcher = (widget.fetcherFactory ?? PriceFetcher.new)();
    try {
      final FetchedPrice got;
      if (s.isHtml) {
        final html = await loadHtmlInApp(
          context,
          url: s.resolveUrl(sym: sym, quote: s.quoteCurrency),
          title: s.nameEn,
        );
        if (html == null || html.isEmpty) throw const PriceFetchException('cancelled');
        got = fetcher.extractFromHtml(s, html: html, symbol: sym);
      } else {
        got = await fetcher.fetchHttp(s, symbol: sym);
      }
      final f = ref.read(formatProvider);
      if (mounted) setState(() => _preview = '${f.money(got.amount)} · ${f.date(got.asOf)}');
    } on Object catch (e) {
      if (mounted) setState(() => _problem = '${l.priceSourceTestFailed}: $e');
    } finally {
      fetcher.close();
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    final s = _build(_id());
    final problem = _check(s);
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    final payload = PriceCatalog.exportSource(s);
    PriceCatalog.parseStrict(payload, builtin: false); // same validation as import
    await ref.read(userPriceSourceStoreProvider).save(s.id, payload);
    if (mounted) Navigator.pop(context, s.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = KakaColors.of(context);
    Widget field(TextEditingController ctrl, String label, {String? hint, bool ltr = true}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Directionality(
        textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
        child: TextField(
          controller: ctrl,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.source == null ? l.priceSourceNew : l.priceSourceEdit)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (widget.source?.builtin ?? false)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l.priceSourceCopyHint, style: TextStyle(color: c.textMuted)),
            ),
          field(_nameEn, l.priceSourceNameEn, ltr: true),
          field(_nameFa, l.priceSourceNameFa, ltr: false),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<PriceSourceKind>(
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.priceSourceKind),
              items: [
                for (final k in [PriceSourceKind.httpJson, PriceSourceKind.httpCsv, PriceSourceKind.httpHtml])
                  DropdownMenuItem(
                    value: k,
                    child: Text(kindLabel(l, k), overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _kind = v!),
            ),
          ),
          field(_url, l.priceSourceUrl('{sym}'), hint: 'https://api.example.com/price?symbol={sym}'),
          if (_kind == PriceSourceKind.httpJson) ...[
            field(_extract, l.priceSourceExtractJson, hint: r'$.data.{sym}.price'),
            field(_asOf, l.priceSourceAsOf, hint: r'$.date'),
          ],
          if (_kind == PriceSourceKind.httpCsv) field(_extract, l.priceSourceExtractCsv, hint: 'Close  /  col:4'),
          if (_kind == PriceSourceKind.httpHtml) ...[
            field(_css, l.priceSourceCss, hint: 'li#l-{sym} span.price'),
            field(_regex, l.priceSourceRegex, hint: r'data-price="(?<price>[0-9.,]+)"'),
            field(_attr, l.priceSourceAttr, hint: 'data-price'),
          ],
          field(_quote, l.priceSourceQuote, hint: 'USD'),
          Text(l.priceSourceClasses, style: TextStyle(color: c.textMuted)),
          Wrap(
            spacing: 6,
            children: [
              for (final k in _classes)
                FilterChip(
                  label: Text(k),
                  selected: _picked.contains(k),
                  onSelected: (v) => setState(() => v ? _picked.add(k) : _picked.remove(k)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          field(_notes, l.priceSourceNotes, ltr: false),
          const Divider(),
          Text(l.priceSourceTestHint, style: TextStyle(color: c.textMuted)),
          Row(
            children: [
              Expanded(child: field(_symbol, l.priceSourceSymbol, hint: 'bitcoin')),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _testing ? null : _test,
                child: _testing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l.priceSourceTest),
              ),
            ],
          ),
          if (_preview != null)
            Text('${l.pricePreviewTitle}: $_preview', style: const TextStyle(fontWeight: FontWeight.w600)),
          if (_problem != null) Text(_problem!, style: const TextStyle(color: Colors.orange)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: Text(l.save)),
        ],
      ),
    );
  }
}

String kindLabel(AppLocalizations l, PriceSourceKind k) => switch (k) {
  PriceSourceKind.httpJson => l.priceKindJson,
  PriceSourceKind.httpCsv => l.priceKindCsv,
  PriceSourceKind.httpHtml => l.priceKindHtml,
  PriceSourceKind.manual => l.setPrice,
};

String priceSourceProblemText(AppLocalizations l, String code) => l.priceSourceErr(code);
