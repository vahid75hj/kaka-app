import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

DateTime _jalali(int y, int m, int d) => DateTime(y + 621, m <= 9 ? m + 3 : m - 9, d);

void main() {
  test('full template imports in one batch, re-import skips duplicates, undo voids everything', () async {
    final db = KakaDatabase.inMemory();
    addTearDown(db.close);
    final accounts = DriftAccountRepository(db);
    final txns = DriftTransactionRepository(db);
    final ledger = LedgerService(accounts, txns);
    final repo = DriftPortfolioRepository(db);
    final rates = DriftExchangeRateRepository(db);
    final portfolio = PortfolioService(repo, ledger, accounts);
    final services = ImportServices(
      ledger: ledger,
      accounts: accounts,
      transactions: txns,
      portfolio: portfolio,
      portfolioRepo: repo,
      debts: DebtService(ledger),
      rates: rates,
      base: Currency.irr,
    );
    Future<ImportContext> ctx() async => ImportContext(
      accounts: await accounts.getAll(),
      instruments: await repo.instruments(),
      platforms: await repo.watchPlatforms().first,
      events: await repo.events(),
      transactions: await txns.watchRecent(limit: 1 << 30).first,
      prices: await repo.watchPrices().first,
      rates: await rates.getAll(),
      base: Currency.irr,
      defaultUnit: DisplayUnit.irt,
      jalali: _jalali,
    );
    final sheets = ImportSchema.classify(ImportTemplates.full());
    final plan = WorkbookImport.parse(sheets, await ctx());
    expect(plan.issues, isEmpty);
    final batch = await WorkbookApply.apply(plan, services);

    Future<Map<String, int>> bal() async => {
      for (final b in await ledger.watchBalances().first) b.account.name: b.balance.minor,
    };
    final b = await bal();
    // Opening 5,000,000 T + salary 25,000,000 − groceries 350,000 − 1,000,000 − 500,000 − buy 1,800,000 + sell 950,000 (toman → ×10 rial).
    expect(b['Sample Bank'], (5000000 + 25000000 - 350000 - 1000000 - 500000 - 1800000 + 950000) * 10);
    expect(b['Sample Cash'], (200000 + 1000000 + 500000) * 10);
    expect(b['Sample Friend'], 3000000);
    expect((await repo.events()).where((e) => e.source == batch.source), hasLength(3));
    expect((await repo.watchPrices().first).single.price.minor, 9600000);
    expect((await rates.getAll()).single.rate.numerator, BigInt.from(1050000));
    expect((await repo.watchPlatforms().first).firstWhere((p) => p.name == 'Sample Broker').buyFeePpm, 3712);

    // Same file again: everything is a duplicate.
    final again = WorkbookImport.parse(sheets, await ctx());
    expect(again.total, 0);
    expect(again.duplicates(ImportSheet.transactions), 3);
    expect(again.duplicates(ImportSheet.trades), 3);

    await batch.undo();
    final live = (await txns.watchRecent(limit: 1 << 30).first).where((t) => !t.isVoided);
    expect(live, isEmpty);
    expect((await repo.events()).where((e) => !e.isVoided), isEmpty);
    expect(await repo.watchPrices().first, isEmpty);
    expect(await rates.getAll(), isEmpty);
    expect((await accounts.getAll()).where((a) => a.type.isBalanceSheet && !a.archived), isEmpty);
  });

  test('a failing row rolls the whole batch back', () async {
    final db = KakaDatabase.inMemory();
    addTearDown(db.close);
    final accounts = DriftAccountRepository(db);
    final txns = DriftTransactionRepository(db);
    final ledger = LedgerService(accounts, txns);
    final repo = DriftPortfolioRepository(db);
    final portfolio = PortfolioService(repo, ledger, accounts);
    final ctx = ImportContext(
      accounts: const [],
      instruments: const [],
      platforms: const [],
      events: const [],
      transactions: const [],
      prices: const [],
      rates: const [],
      base: Currency.irr,
      defaultUnit: DisplayUnit.irt,
      jalali: _jalali,
    );
    // Selling more than owned is only caught when applied.
    final plan = WorkbookImport.parse({
      ImportSheet.transactions: [
        ['date', 'type', 'amount', 'account'],
        ['2026-10-01', 'income', '100', 'Bank'],
      ],
      ImportSheet.assets: [
        ['symbol'],
        ['X'],
      ],
      ImportSheet.trades: [
        ['date', 'kind', 'asset', 'quantity', 'total'],
        ['2026-10-02', 'sell', 'X', '5', '10'],
      ],
    }, ctx);
    expect(plan.issues, isEmpty);
    await expectLater(
      WorkbookApply.apply(
        plan,
        ImportServices(
          ledger: ledger,
          accounts: accounts,
          transactions: txns,
          portfolio: portfolio,
          portfolioRepo: repo,
          debts: DebtService(ledger),
          rates: DriftExchangeRateRepository(db),
          base: Currency.irr,
        ),
      ),
      throwsA(isA<DomainException>()),
    );
    expect((await txns.watchRecent(limit: 100).first).where((t) => !t.isVoided), isEmpty);
    expect((await repo.instruments()).where((i) => !i.archived), isEmpty);
  });
}
