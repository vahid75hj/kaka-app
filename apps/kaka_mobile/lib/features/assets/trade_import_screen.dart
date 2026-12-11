import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kaka_domain/kaka_domain.dart';

import '../../app/providers.dart';
import '../../core/l10n_x.dart';
import '../../core/widgets.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/kaka_colors.dart';
import '../import/import_screen.dart' show jalaliToGregorian;
import '../import/xlsx_reader.dart';
import 'asset_ui.dart';

/// Buy/sell CSV import: map columns, preview with duplicates marked, import as one undoable batch.
class TradeImportScreen extends ConsumerStatefulWidget {
  const TradeImportScreen({super.key, this.initialTable});

  /// For tests: a parsed table instead of a picked file.
  final List<List<String>>? initialTable;

  @override
  ConsumerState<TradeImportScreen> createState() => _TradeImportScreenState();
}

class _TradeImportScreenState extends ConsumerState<TradeImportScreen> {
  List<List<String>>? _table;
  TradeMapping _mapping = const TradeMapping({});
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialTable != null) _setTable(widget.initialTable!);
  }

  void _setTable(List<List<String>> t) {
    _table = t;
    _mapping = t.isEmpty ? const TradeMapping({}) : TradeMapping.detect(t.first);
  }

  Future<void> _pick() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt', 'tsv', 'xlsx'],
    );
    if (picked.isEmpty || !mounted) return;
    final bytes = await picked.first.xFile.readAsBytes();
    if (!mounted) return;
    try {
      final t = picked.first.name.toLowerCase().endsWith('.xlsx')
          ? XlsxReader.read(bytes)
          : CsvReader.parse(utf8.decode(bytes));
      setState(() {
        _error = null;
        _setTable(t);
      });
    } on Object {
      setState(() => _error = context.l10n.importNotUtf8);
    }
  }

  String _label(AppLocalizations l, TradeField f) => switch (f) {
    TradeField.date => l.tradeFieldDate,
    TradeField.side => l.tradeFieldSide,
    TradeField.asset => l.tradeFieldAsset,
    TradeField.quantity => l.tradeFieldQuantity,
    TradeField.total => l.tradeFieldTotal,
    TradeField.price => l.tradeFieldPrice,
    TradeField.fee => l.tradeFieldFee,
    TradeField.currency => l.tradeFieldCurrency,
    TradeField.note => l.tradeFieldNote,
    TradeField.voided => 'voided',
  };

  TradeReadResult? _read() {
    final t = _table;
    if (t == null || t.isEmpty || !_mapping.isValid) return null;
    final s = ref.read(settingsProvider);
    final base = s.baseUnit;
    final r = TradeImport.read(
      t,
      _mapping,
      ref.read(instrumentsProvider).value ?? const <Instrument>[],
      defaultCurrency: base.currency,
      unitFor: (c) => c == base.currency ? base : DisplayUnit.of(c),
      jalali: jalaliToGregorian,
    );
    final existing = ref.read(portfolioEventsProvider).value ?? const <PortfolioEvent>[];
    return TradeReadResult(TradeImport.markDuplicates(r.rows, existing), r.errors, skipped: r.skipped);
  }

  Future<void> _import(List<TradeRow> rows) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final svc = ref.read(portfolioServiceProvider);
    final batch = 'import:${Ids.next()}';
    setState(() => _busy = true);
    var n = 0;
    try {
      // Oldest first so sales find their lots.
      for (final r in [...rows]..sort((a, b) => a.date.compareTo(b.date))) {
        await svc.record(
          instrumentId: r.instrument.id,
          kind: r.side,
          currency: r.currency,
          qty: r.qty,
          gross: r.total,
          fee: r.fee,
          at: r.date,
          note: r.note,
          source: batch,
        );
        n++;
      }
    } on DomainException catch (e) {
      // Keep it all-or-nothing: undo what this batch already recorded.
      await svc.voidBySource(batch);
      if (mounted) setState(() => _error = e.code);
      n = 0;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (n == 0) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(ref.read(formatProvider).digits(l.tradeImportDone('$n'))),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(label: l.undo, onPressed: () => svc.voidBySource(batch)),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = KakaColors.of(context);
    final f = ref.watch(formatProvider);
    final fa = ref.watch(settingsProvider).isPersian;
    ref.watch(instrumentsProvider);
    ref.watch(portfolioEventsProvider);
    final t = _table;
    final header = t == null || t.isEmpty ? const <String>[] : t.first;
    final result = _read();
    final fresh = result?.rows.where((r) => !r.duplicate).toList() ?? const <TradeRow>[];
    final dups = (result?.rows.length ?? 0) - fresh.length;

    return Scaffold(
      appBar: AppBar(title: Text(l.tradeImport)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Text(l.tradeImportHint, style: TextStyle(color: c.textMuted, height: 1.5)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.upload_file_rounded), label: Text(l.pickFile)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: c.negative)),
            ),
          if (header.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final field in TradeField.values.where((x) => x != TradeField.voided))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DropdownButtonFormField<int?>(
                  key: ValueKey('map-${field.name}-${_mapping.columns[field]}'),
                  initialValue: _mapping.columns[field],
                  isExpanded: true,
                  decoration: InputDecoration(labelText: _label(l, field)),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l.notMapped)),
                    for (var i = 0; i < header.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(header[i].isEmpty ? '#${i + 1}' : header[i], overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _mapping = _mapping.withField(field, v)),
                ),
              ),
          ],
          if (result != null) ...[
            const SizedBox(height: 8),
            Text(f.digits(l.tradeImportReady('${fresh.length}')), style: const TextStyle(fontWeight: FontWeight.w700)),
            if (dups > 0) Text(f.digits(l.tradeImportDuplicates('$dups')), style: TextStyle(color: c.textMuted)),
            if (result.errors.isNotEmpty)
              Text(
                f.digits('${l.tradeImportErrors('${result.errors.length}')}: ${result.errors.keys.take(8).join('، ')}'),
                style: TextStyle(color: c.negative),
              ),
            const SizedBox(height: 8),
            for (final r in result.rows.take(50))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: KCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            r.side == EventKind.buy ? l.buy : l.sell,
                            r.instrument.name(fa),
                            f.digits(Qty.format(r.qty, r.instrument.qtyScale)),
                            f.date(r.date),
                            if (r.duplicate) l.duplicateTag,
                          ].join(' · '),
                          style: TextStyle(color: r.duplicate ? c.textMuted : null),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AmountText(moneyOrHidden(f, Money(r.total, r.currency), hide: false)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            KPrimaryButton(
              onPressed: fresh.isEmpty || _busy ? null : () => _import(fresh),
              child: Text(f.digits(l.tradeImportDo('${fresh.length}'))),
            ),
          ],
        ],
      ),
    );
  }
}
