import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/l10n_x.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/kaka_colors.dart';
import '../people/people_screen.dart' show debtServiceProvider;
import 'import_screen.dart' show jalaliToGregorian;
import 'xlsx_reader.dart';
import 'xlsx_writer.dart';

/// Read a picked file into tabs: every worksheet of an .xlsx, or one table for CSV/TSV.
Map<String, List<List<String>>> readImportFile(String name, List<int> bytes) => name.toLowerCase().endsWith('.xlsx')
    ? XlsxReader.readAll(Uint8List.fromList(bytes))
    : {'': CsvReader.parse(utf8.decode(bytes))};

/// Excel import for everything: Simple (one Transactions tab) or Full (any subset of tabs in one
/// workbook). Preview per tab with row-numbered problems; import is one batch with Undo.
class WorkbookImportScreen extends ConsumerStatefulWidget {
  const WorkbookImportScreen({super.key, this.initialSheets});

  /// For tests: tabs instead of a picked file.
  final Map<String, List<List<String>>>? initialSheets;

  @override
  ConsumerState<WorkbookImportScreen> createState() => _WorkbookImportScreenState();
}

class _WorkbookImportScreenState extends ConsumerState<WorkbookImportScreen> {
  bool _full = false;
  bool _busy = false;
  bool _noTabs = false;
  String? _error;
  ImportPlan? _plan;

  @override
  void initState() {
    super.initState();
    if (widget.initialSheets != null) WidgetsBinding.instance.addPostFrameCallback((_) => _load(widget.initialSheets!));
  }

  ImportServices _services() => ImportServices(
    ledger: ref.read(ledgerProvider),
    accounts: ref.read(accountRepositoryProvider),
    transactions: ref.read(transactionRepositoryProvider),
    portfolio: ref.read(portfolioServiceProvider),
    portfolioRepo: ref.read(portfolioRepositoryProvider),
    debts: ref.read(debtServiceProvider),
    rates: ref.read(exchangeRateRepositoryProvider),
    base: ref.read(settingsProvider).baseUnit.currency,
  );

  Future<ImportContext> _context() async {
    final s = _services();
    final unit = ref.read(settingsProvider).baseUnit;
    return ImportContext(
      accounts: await s.accounts.getAll(),
      instruments: await s.portfolioRepo.instruments(),
      platforms: await s.portfolioRepo.watchPlatforms().first,
      events: await s.portfolioRepo.events(),
      transactions: await s.transactions.watchRecent(limit: 1 << 30).first,
      prices: await s.portfolioRepo.watchPrices().first,
      rates: await s.rates.getAll(),
      base: unit.currency,
      defaultUnit: unit,
      jalali: jalaliToGregorian,
    );
  }

  Future<void> _load(Map<String, List<List<String>>> tabs) async {
    final sheets = ImportSchema.classify(tabs);
    if (sheets.isEmpty) {
      setState(() {
        _plan = null;
        _noTabs = true;
      });
      return;
    }
    final plan = WorkbookImport.parse(sheets, await _context());
    if (mounted) {
      setState(() {
        _plan = plan;
        _noTabs = false;
        _error = null;
      });
    }
  }

  Future<void> _pick() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv', 'tsv', 'txt'],
    );
    if (picked.isEmpty || !mounted) return;
    final f = picked.first;
    try {
      await _load(readImportFile(f.name, await f.xFile.readAsBytes()));
    } on Object {
      if (mounted) setState(() => _error = context.l10n.importNotUtf8);
    }
  }

  Future<void> _shareXlsx(String file, Map<String, List<List<String>>> tabs) async {
    final path = '${(await getTemporaryDirectory()).path}/$file';
    await File(path).writeAsBytes(XlsxWriter.write(tabs), flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')]),
    );
  }

  Future<void> _import() async {
    final plan = _plan;
    if (plan == null) return;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final batch = await WorkbookApply.apply(plan, _services());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _plan = null;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(l.wbDone(plan.total)),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(label: l.undo, onPressed: batch.undo),
        ),
      );
    } on Object catch (e) {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(l.wbFailed(e is DomainException ? (e.message ?? '$e') : '$e'))));
    }
  }

  static String sheetLabel(AppLocalizations l, ImportSheet s) => switch (s) {
    ImportSheet.accounts => l.wbSheet_accounts,
    ImportSheet.categories => l.wbSheet_categories,
    ImportSheet.transactions => l.wbSheet_transactions,
    ImportSheet.transfers => l.wbSheet_transfers,
    ImportSheet.platforms => l.wbSheet_platforms,
    ImportSheet.assets => l.wbSheet_assets,
    ImportSheet.people => l.wbSheet_people,
    ImportSheet.trades => l.wbSheet_trades,
    ImportSheet.prices => l.wbSheet_prices,
    ImportSheet.rates => l.wbSheet_rates,
  };

  static String problem(AppLocalizations l, ImportIssue i) => switch (i.code) {
    'missing_column' => l.wbErrMissingColumn(i.detail ?? ''),
    'bad_date' => l.wbErrDate,
    'bad_amount' => l.wbErrAmount,
    'bad_type' => l.wbErrType,
    'unknown_asset' || 'unknown_platform' || 'unknown_account' => l.wbErrUnknown(i.detail ?? ''),
    'bad_currency' => l.wbErrCurrency,
    'currency_mismatch' => l.wbErrCurrencyMismatch,
    'same_account' => l.wbErrSameAccount,
    'bad_quantity' => l.wbErrQuantity,
    'total_required' => l.wbErrTotal,
    'bad_kind' => l.wbErrKind,
    'bad_rate' || 'rate_of_base' => l.wbErrRate,
    'bad_direction' => l.wbErrDirection,
    'name_required' || 'symbol_required' || 'account_required' || 'to_account_required' => l.wbErrRequired,
    _ => i.detail == null ? l.wbErrOther : '${l.wbErrOther} (${i.detail})',
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = KakaColors.of(context);
    final plan = _plan;
    return Scaffold(
      appBar: AppBar(title: Text(l.wbImport)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.wbModeSimple)),
              ButtonSegment(value: true, label: Text(l.wbModeFull)),
            ],
            selected: {_full},
            onSelectionChanged: (v) => setState(() => _full = v.first),
          ),
          const SizedBox(height: 12),
          Text(_full ? l.wbFullInfo : l.wbSimpleInfo, style: TextStyle(color: c.textMuted)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('wb-template'),
            icon: const Icon(Icons.download_rounded),
            label: Text(l.wbTemplate),
            onPressed: () => _full
                ? _shareXlsx(ImportTemplates.fullFile, ImportTemplates.full())
                : _shareXlsx(ImportTemplates.simpleFile, ImportTemplates.simple()),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('wb-pick'),
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(l.wbPick),
            onPressed: _busy ? null : _pick,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: c.negative)),
            ),
          if (_noTabs)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(l.wbNoTabs, style: TextStyle(color: c.negative)),
            ),
          if (plan != null) ...[
            const SizedBox(height: 16),
            for (final s in ImportSheet.values)
              if (plan.records.containsKey(s) || plan.issues.any((i) => i.sheet == s))
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sheetLabel(l, s), style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(l.wbSheetCounts(plan.count(s), plan.duplicates(s))),
                        for (final i in plan.issues.where((i) => i.sheet == s))
                          Text(l.wbRow(i.row, problem(l, i)), style: TextStyle(color: c.negative, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            if (plan.issues.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l.wbErrors(plan.issues.map((i) => '${i.sheet.name}:${i.row}').toSet().length)),
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('wb-import'),
              onPressed: _busy || plan.total == 0 ? null : _import,
              child: Text(plan.total == 0 ? l.wbNothing : l.wbImportN(plan.total)),
            ),
          ],
        ],
      ),
    );
  }
}
