import 'dart:io';

import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

void main() {
  test('lend, partial settle, void, borrow and existing debt all reach net worth', () async {
    final db = KakaDatabase.inMemory();
    addTearDown(db.close);
    final ledger = LedgerService(DriftAccountRepository(db), DriftTransactionRepository(db));
    final debts = DebtService(ledger);
    const irr = Currency.irr;
    final bank = await ledger.createAccount(
      name: 'Bank',
      type: AccountType.asset,
      currency: irr,
      openingBalance: const Money(1000, irr),
    );
    Future<Map<String, int>> bal() async => {
      for (final b in await ledger.watchBalances().first) b.account.name: b.balance.minor,
    };
    Future<int> worth() async =>
        NetWorth.of(await ledger.watchBalances().first, const [], CurrencyConverter(irr, const [])).total.minor;

    final ali = await debts.open(
      person: 'Ali',
      role: AccountRole.receivable,
      currency: irr,
      amount: const Money(300, irr),
      cash: bank,
    );
    expect(ali.type, AccountType.asset);
    expect((await bal())['Ali'], 300);
    expect((await bal())['Bank'], 700);
    expect(await worth(), 1000, reason: 'lending moves money, it does not lose it');

    await debts.settle(ali, const Money(100, irr), cash: bank, outstanding: const Money(300, irr));
    expect((await bal())['Ali'], 200);
    await expectLater(
      debts.settle(ali, const Money(201, irr), cash: bank, outstanding: const Money(200, irr)),
      throwsA(isA<DomainException>().having((e) => e.code, 'code', 'debt.over_settle')),
    );

    // Undo the partial payment by voiding its transaction.
    final txns = await DriftTransactionRepository(db).watchRecent().first;
    final payment = txns.firstWhere((t) => t.postings.any((p) => p.accountId == ali.id && p.amount.minor == -100));
    await ledger.voidTransaction(payment);
    expect((await bal())['Ali'], 300);

    final sara = await debts.open(
      person: 'Sara',
      role: AccountRole.payable,
      currency: irr,
      amount: const Money(50, irr),
      cash: bank,
    );
    expect(sara.type, AccountType.liability);
    expect(DebtService.outstanding(sara, Money((await bal())['Sara']!, irr)), const Money(50, irr));
    expect(await worth(), 1000);

    // An old debt without moving money now: net worth drops by what you owe.
    await debts.open(person: 'Shop', role: AccountRole.payable, currency: irr, amount: const Money(40, irr));
    expect(await worth(), 960);

    final stored = (await DriftAccountRepository(db).getAll()).where((a) => a.role != AccountRole.normal);
    expect(
      stored.map((a) => (a.name, a.role)),
      containsAll([('Ali', AccountRole.receivable), ('Sara', AccountRole.payable)]),
    );
  });

  test('v8 ledger upgrades to v9; old accounts become normal', () async {
    final dir = Directory.systemTemp.createTempSync('kaka_v8');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/l.db');
    var db = KakaDatabase.open(file, key: 'k');
    final ledger = LedgerService(DriftAccountRepository(db), DriftTransactionRepository(db));
    await ledger.createAccount(name: 'Bank', type: AccountType.asset, currency: Currency.irr);
    await db.customStatement('ALTER TABLE accounts DROP COLUMN role');
    await db.customStatement('ALTER TABLE platforms DROP COLUMN buy_fee_ppm');
    await db.customStatement('ALTER TABLE platforms DROP COLUMN sell_fee_ppm');
    await dropV11(db);
    await db.customStatement('PRAGMA user_version = 8');
    await db.close();

    db = KakaDatabase.open(file, key: 'k');
    addTearDown(db.close);
    final all = await DriftAccountRepository(db).getAll();
    expect(all.single.role, AccountRole.normal);
    expect(db.schemaVersion, 11);
  });

  test('v9 ledger upgrades to v10; platform fee profiles round-trip', () async {
    final dir = Directory.systemTemp.createTempSync('kaka_v9');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/l.db');
    var db = KakaDatabase.open(file, key: 'k');
    var repo = DriftPortfolioRepository(db);
    await repo.upsertPlatform(const AssetPlatform(id: 'p', name: 'Broker', kind: PlatformKind.broker));
    await db.customStatement('ALTER TABLE platforms DROP COLUMN buy_fee_ppm');
    await db.customStatement('ALTER TABLE platforms DROP COLUMN sell_fee_ppm');
    await dropV11(db);
    await db.customStatement('PRAGMA user_version = 9');
    await db.close();

    db = KakaDatabase.open(file, key: 'k');
    addTearDown(db.close);
    repo = DriftPortfolioRepository(db);
    expect((await repo.watchPlatforms().first).single.buyFeePpm, isNull);
    await repo.upsertPlatform(
      const AssetPlatform(id: 'p', name: 'Broker', kind: PlatformKind.broker, buyFeePpm: 3712, sellFeePpm: 8800),
    );
    final p = (await repo.watchPlatforms().first).single;
    expect((p.buyFeePpm, p.sellFeePpm), (3712, 8800));
    expect(db.schemaVersion, 11);
  });

  test('v10 ledger upgrades to v11; trade and price drafts round-trip', () async {
    final dir = Directory.systemTemp.createTempSync('kaka_v10');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/l.db');
    var db = KakaDatabase.open(file, key: 'k');
    var repo = DriftDraftRepository(db);
    final at = DateTime(2026, 12, 1);
    await repo.upsert(
      Draft(id: 'old', source: DraftSource.sms, isExpense: true, amount: const Money(5, Currency.irr), createdAt: at),
    );
    await dropV11(db);
    await db.customStatement('PRAGMA user_version = 10');
    await db.close();

    db = KakaDatabase.open(file, key: 'k');
    addTearDown(db.close);
    repo = DriftDraftRepository(db);
    expect((await repo.findById('old'))!.kind, DraftKind.transaction);
    await repo.upsert(
      Draft(
        id: 't',
        source: DraftSource.ai,
        isExpense: false,
        amount: const Money(900, Currency.irr),
        createdAt: at,
        kind: DraftKind.trade,
        instrumentId: 'coin',
        qty: 3000,
      ),
    );
    final t = (await repo.findById('t'))!;
    expect((t.kind, t.instrumentId, t.qty, t.isExpense), (DraftKind.trade, 'coin', 3000, false));
    expect(db.schemaVersion, 11);
  });
}

/// Removes the v11 draft columns so an older user_version is realistic.
Future<void> dropV11(KakaDatabase db) async {
  for (final c in ['kind', 'instrument_id', 'qty']) {
    await db.customStatement('ALTER TABLE drafts DROP COLUMN $c');
  }
}
