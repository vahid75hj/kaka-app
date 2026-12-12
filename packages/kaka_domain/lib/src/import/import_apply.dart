import '../fx/exchange_rate.dart';
import '../fx/rational.dart';
import '../ids.dart';
import '../ledger/account.dart';
import '../ledger/debts.dart';
import '../ledger/ledger_service.dart';
import '../ledger/repositories.dart';
import '../money/currency.dart';
import '../money/money.dart';
import '../portfolio/event.dart';
import '../portfolio/instrument.dart';
import '../portfolio/portfolio_service.dart';
import 'import_schema.dart';
import 'workbook_import.dart';

/// Category used when a transaction row has none.
const importFallbackCategory = 'Imported';

/// One applied import. [undo] voids its transactions and asset events, archives the
/// accounts, assets and platforms it created, and removes its prices and rates.
class ImportBatch {
  ImportBatch._(this.source, this._s);
  final String source;
  final ImportServices _s;
  Map<String, Set<String>> _before = const {};
  final created = <String, List<String>>{};

  Future<Map<String, Set<String>>> _ids() async => {
    'txn': {for (final t in await _s.transactions.watchRecent(limit: 1 << 30).first) t.id},
    'account': {for (final a in await _s.accounts.getAll()) a.id},
    'instrument': {for (final i in await _s.portfolioRepo.instruments()) i.id},
    'platform': {for (final p in await _s.portfolioRepo.watchPlatforms().first) p.id},
    'price': {for (final p in await _s.portfolioRepo.watchPrices().first) p.id},
    'rate': {for (final r in await _s.rates.getAll()) r.id},
  };

  Future<void> _snapshot() async {
    _before = await _ids();
  }

  Future<void> _collect() async {
    final m = await _ids();
    for (final e in m.entries) {
      created[e.key] = e.value.difference(_before[e.key] ?? const {}).toList();
    }
  }

  int get transactionCount => created['txn']?.length ?? 0;

  Future<void> undo() async {
    await _collect();
    await _s.portfolio.voidBySource(source);
    final txns = {for (final t in await _s.transactions.watchRecent(limit: 1 << 30).first) t.id: t};
    for (final id in created['txn']!) {
      if (txns[id]?.isVoided == false) await _s.ledger.voidById(id);
    }
    for (final id in created['price']!) {
      await _s.portfolioRepo.deletePrice(id);
    }
    for (final id in created['rate']!) {
      await _s.rates.delete(id);
    }
    for (final a in await _s.accounts.getAll()) {
      if (created['account']!.contains(a.id)) await _s.accounts.upsert(a.copyWith(archived: true));
    }
    for (final i in await _s.portfolioRepo.instruments()) {
      if (created['instrument']!.contains(i.id)) await _s.portfolioRepo.upsertInstrument(i.copyWith(archived: true));
    }
    for (final p in await _s.portfolioRepo.watchPlatforms().first) {
      if (created['platform']!.contains(p.id)) {
        await _s.portfolioRepo.upsertPlatform(
          AssetPlatform(
            id: p.id,
            name: p.name,
            kind: p.kind,
            archived: true,
            buyFeePpm: p.buyFeePpm,
            sellFeePpm: p.sellFeePpm,
          ),
        );
      }
    }
  }
}

/// The services an import writes through (all ledger rules apply).
class ImportServices {
  ImportServices({
    required this.ledger,
    required this.accounts,
    required this.transactions,
    required this.portfolio,
    required this.portfolioRepo,
    required this.debts,
    required this.rates,
    required this.base,
  });
  final LedgerService ledger;
  final AccountRepository accounts;
  final TransactionRepository transactions;
  final PortfolioService portfolio;
  final PortfolioRepository portfolioRepo;
  final DebtService debts;
  final ExchangeRateRepository rates;
  final Currency base;
}

abstract final class WorkbookApply {
  /// Applies the non-duplicate records in dependency order as one batch. On any
  /// failure everything already written is undone and the error is rethrown.
  static Future<ImportBatch> apply(ImportPlan plan, ImportServices s) async {
    final batch = ImportBatch._('import:${Ids.next()}', s);
    await batch._snapshot();
    try {
      await _apply(plan, batch.source, s);
    } catch (_) {
      await batch.undo();
      rethrow;
    }
    await batch._collect();
    return batch;
  }

  static Future<void> _apply(ImportPlan plan, String source, ImportServices s) async {
    Iterable<Map<String, Object?>> rows(ImportSheet sh) =>
        (plan.records[sh] ?? const <ImportRecord>[]).where((r) => !r.duplicate).map((r) => r.values);
    Future<Map<String, Account>> moneyAccounts() async => {
      for (final a in await s.accounts.getAll())
        if (a.type.isBalanceSheet && !a.isSystem && !a.archived) importKey(a.name): a,
    };
    int byDate(Map<String, Object?> a, Map<String, Object?> b) =>
        (a['date']! as DateTime).compareTo(b['date']! as DateTime);

    for (final v in rows(ImportSheet.rates)) {
      final d = v['date']! as DateTime;
      await s.rates.upsert(
        ExchangeRate(
          id: Ids.next(),
          currency: v['currency']! as Currency,
          base: s.base,
          date: DateTime(d.year, d.month, d.day),
          rate: v['rate']! as Decimal,
        ),
      );
    }
    for (final v in rows(ImportSheet.accounts)) {
      final opening = v['opening'] as Money?;
      await s.ledger.createAccount(
        name: v['name']! as String,
        type: v['type']! as AccountType,
        currency: v['currency']! as Currency,
        openingBalance: opening == null || opening.isZero ? null : opening,
      );
    }
    for (final v in rows(ImportSheet.categories)) {
      await s.ledger.ensureCategory((v['name']! as String).trim(), v['type']! as AccountType, s.base);
    }
    for (final v in rows(ImportSheet.platforms)) {
      await s.portfolio.savePlatform(
        name: v['name']! as String,
        kind: v['kind']! as PlatformKind,
        buyFeePpm: v['buy_fee'] as int?,
        sellFeePpm: v['sell_fee'] as int?,
      );
    }
    for (final v in rows(ImportSheet.assets)) {
      final unit = v['unit']! as String;
      final fa = v['name_fa']! as String;
      await s.portfolio.saveInstrument(
        Instrument(
          id: Ids.next(),
          assetClass: v['class']! as AssetClass,
          nameFa: fa.isEmpty ? v['name_en']! as String : fa,
          nameEn: v['name_en']! as String,
          unitFa: unit,
          unitEn: unit,
          qtyScale: v['decimals']! as int,
          symbol: v['symbol']! as String,
          quoteCurrency: v['quote'] as Currency?,
        ),
      );
    }
    for (final v in rows(ImportSheet.people)) {
      final m = v['amount']! as Money;
      await s.debts.open(
        person: v['name']! as String,
        role: v['role']! as AccountRole,
        currency: m.currency,
        amount: m,
      );
    }
    final dated = [...rows(ImportSheet.transactions), ...rows(ImportSheet.transfers)]..sort(byDate);
    var accs = await moneyAccounts();
    for (final v in dated) {
      final m = v['amount']! as Money;
      Future<Account> acc(String name) async {
        final a = accs[importKey(name)];
        if (a != null) return a;
        final created = await s.ledger.createAccount(name: name.trim(), type: AccountType.asset, currency: m.currency);
        accs = await moneyAccounts();
        return created;
      }

      final from = await acc(v['account']! as String);
      final at = v['date']! as DateTime;
      final note = v['note']! as String;
      final category = (v['category'] as String?)?.trim() ?? importFallbackCategory;
      switch (v['kind']) {
        case 'transfer':
          final to = await acc(v['to_account']! as String);
          await s.ledger.recordTransfer(from: from, to: to, amount: m, at: at, note: note);
        case 'expense':
          final c = await s.ledger.ensureCategory(category, AccountType.expense, m.currency);
          await s.ledger.recordExpense(from: from, category: c, amount: m, at: at, note: note);
        default:
          final c = await s.ledger.ensureCategory(category, AccountType.income, m.currency);
          await s.ledger.recordIncome(to: from, category: c, amount: m, at: at, note: note);
      }
    }
    final instruments = await s.portfolioRepo.instruments();
    String inst(Object? key) => instruments.firstWhere((i) => instrumentMatches(i, importKey(key! as String))).id;
    final platformIds = {for (final p in await s.portfolioRepo.watchPlatforms().first) importKey(p.name): p.id};
    accs = await moneyAccounts();
    for (final v in rows(ImportSheet.trades).toList()..sort(byDate)) {
      final kind = v['kind']! as EventKind;
      final cost = v['cost'] as int?;
      final custom = kind == EventKind.opening || kind == EventKind.giftIn || kind == EventKind.adjustIn;
      final cash = v['cash_account'] as String?;
      await s.portfolio.record(
        instrumentId: inst(v['asset']),
        kind: kind,
        currency: v['currency']! as Currency,
        qty: v['qty']! as int,
        gross: v['total'] as int?,
        fee: v['fee']! as int,
        costMode: custom ? (cost == null ? CostMode.unknown : CostMode.custom) : CostMode.paid,
        cost: custom ? cost : null,
        platformId: v['platform'] == null ? null : platformIds[importKey(v['platform']! as String)],
        cash: cash == null ? null : accs[importKey(cash)],
        at: v['date']! as DateTime,
        note: v['note']! as String,
        source: source,
      );
    }
    for (final v in rows(ImportSheet.prices)) {
      await s.portfolio.setPrice(inst(v['asset']), v['price']! as Money, v['date']! as DateTime, source: 'import');
    }
  }
}
