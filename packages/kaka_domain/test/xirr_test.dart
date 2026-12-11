import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

const _coin = Instrument(
  id: 'coin',
  assetClass: AssetClass.coin,
  nameFa: 'سکه',
  nameEn: 'Coin',
  unitFa: 'عدد',
  unitEn: 'pcs',
  qtyScale: 0,
);

PortfolioEvent _e(String id, EventKind k, DateTime at, {int qty = 0, int? gross, int? cost, CostMode? mode}) =>
    PortfolioEvent(
      id: id,
      instrumentId: 'coin',
      kind: k,
      at: at,
      currency: Currency.irr,
      qty: qty,
      gross: gross,
      cost: cost,
      costMode: mode ?? (k == EventKind.buy || k == EventKind.sell ? CostMode.paid : CostMode.custom),
    );

void main() {
  test('one year, +10% is 10%', () {
    final r = Xirr.solve([CashFlow(DateTime(2025, 1, 1), -1000), CashFlow(DateTime(2026, 1, 1), 1100)]);
    expect(r, closeTo(0.10, 1e-9));
  });

  test('matches the spreadsheet XIRR reference example', () {
    final r = Xirr.solve([
      CashFlow(DateTime(2008, 1, 1), -10000),
      CashFlow(DateTime(2008, 3, 1), 2750),
      CashFlow(DateTime(2008, 10, 30), 4250),
      CashFlow(DateTime(2009, 2, 15), 3250),
      CashFlow(DateTime(2009, 4, 1), 2750),
    ]);
    expect(r, closeTo(0.373362535, 1e-6));
  });

  test('losses, total loss and undefined cases', () {
    expect(
      Xirr.solve([CashFlow(DateTime(2025, 1, 1), -1000), CashFlow(DateTime(2027, 1, 1), 810)]),
      closeTo(-0.1, 1e-3),
    );
    expect(Xirr.solve([CashFlow(DateTime(2025, 1, 1), -1000), CashFlow(DateTime(2026, 1, 1), 0)]), isNull);
    expect(Xirr.solve([CashFlow(DateTime(2025, 1, 1), -1000)]), isNull);
    expect(Xirr.solve([CashFlow(DateTime(2025, 1, 1), -1000), CashFlow(DateTime(2025, 1, 1), 1100)]), isNull);
  });

  test('holding flows: buys, partial sale, cash income and today value', () {
    final events = [
      _e('a', EventKind.buy, DateTime(2025, 1, 1), qty: 2, gross: 2000),
      _e('b', EventKind.sell, DateTime(2025, 7, 1), qty: 1, gross: 1200),
      _e('c', EventKind.income, DateTime(2025, 12, 1), gross: 50),
      _e('v', EventKind.buy, DateTime(2025, 2, 1), qty: 5, gross: 1),
    ];
    final voided = PortfolioEvent(
      id: 'v',
      instrumentId: 'coin',
      kind: EventKind.buy,
      at: DateTime(2025, 2, 1),
      currency: Currency.irr,
      qty: 5,
      gross: 1,
      voidedAt: DateTime(2025, 2, 2),
    );
    events[3] = voided;
    final h = CostBasis.compute([_coin], events).holdings.values.single;
    final now = DateTime(2026, 1, 1);
    final view = HoldingView(
      h,
      PriceQuote(id: 'p', instrumentId: 'coin', price: const Money(1300, Currency.irr), asOf: now),
      staleAfter: const Duration(days: 3),
      now: now,
    );
    final flows = Xirr.holdingFlows(events, view, now)!;
    expect([for (final f in flows) f.amount], [-2000, 1200, 50, 1300]);
    final r = Xirr.solve(flows)!;
    expect(r, closeTo(0.382, 0.002));

    // No price for a remaining quantity → unknown.
    final noPrice = HoldingView(h, null, staleAfter: const Duration(days: 3), now: now);
    expect(Xirr.holdingFlows(events, noPrice, now), isNull);
    // Opening balance of unknown cost → unknown.
    final unknown = [...events, _e('o', EventKind.opening, DateTime(2024, 1, 1), qty: 1, mode: CostMode.unknown)];
    expect(Xirr.holdingFlows(unknown, view, now), isNull);
  });

  test('portfolio flows convert to base at today\'s rate and skip what cannot be valued', () {
    final usdCoin = PortfolioEvent(
      id: 'u',
      instrumentId: 'btc',
      kind: EventKind.buy,
      at: DateTime(2025, 1, 1),
      currency: Currency.usd,
      qty: 1,
      gross: 10000,
    );
    const btc = Instrument(
      id: 'btc',
      assetClass: AssetClass.crypto,
      nameFa: 'بیت',
      nameEn: 'BTC',
      unitFa: '',
      unitEn: '',
      qtyScale: 0,
    );
    final events = [_e('a', EventKind.buy, DateTime(2025, 1, 1), qty: 1, gross: 1000), usdCoin];
    final now = DateTime(2026, 1, 1);
    final result = CostBasis.compute([_coin, btc], events);
    final views = [
      for (final h in result.holdings.values)
        HoldingView(
          h,
          h.instrument.id == 'coin'
              ? PriceQuote(id: 'p', instrumentId: 'coin', price: const Money(1100, Currency.irr), asOf: now)
              : null,
          staleAfter: const Duration(days: 3),
          now: now,
        ),
    ];
    final fx = CurrencyConverter(Currency.irr, const []);
    final p = Xirr.portfolioFlows(events, views, fx, now);
    expect(p.skipped, {'btc'});
    expect([for (final f in p.flows) f.amount], [-1000, 1100]);
    expect(Xirr.solve(p.flows), closeTo(0.10, 1e-9));
  });

  test('portfolio flows use the rate on/before each date; today\'s value the latest rate', () {
    ExchangeRate rate(String id, DateTime d, String r) =>
        ExchangeRate(id: id, currency: Currency.usd, base: Currency.irr, date: d, rate: Decimal.parse(r));
    final fx = CurrencyConverter(Currency.irr, [
      rate('a', DateTime(2025, 1, 1), '600000'),
      rate('b', DateTime(2026, 1, 1), '1000000'),
    ]);
    const btc = Instrument(
      id: 'btc',
      assetClass: AssetClass.crypto,
      nameFa: 'بیت',
      nameEn: 'BTC',
      unitFa: '',
      unitEn: '',
      qtyScale: 0,
    );
    PortfolioEvent buy(String id, DateTime at) => PortfolioEvent(
      id: id,
      instrumentId: 'btc',
      kind: EventKind.buy,
      at: at,
      currency: Currency.usd,
      qty: 1,
      gross: 10000,
    );
    final now = DateTime(2026, 6, 1);
    List<HoldingView> views(List<PortfolioEvent> ev) => [
      for (final h in CostBasis.compute([btc], ev).holdings.values)
        HoldingView(
          h,
          PriceQuote(id: 'p', instrumentId: 'btc', price: const Money(5500, Currency.usd), asOf: now),
          staleAfter: const Duration(days: 3),
          now: now,
        ),
    ];
    final ev = [buy('x', DateTime(2025, 6, 1))];
    final p = Xirr.portfolioFlows(ev, views(ev), fx, now);
    expect([for (final f in p.flows) f.amount], [-60000000, 55000000]);
    expect(p.todayRateUsed, isFalse);

    final old = [buy('y', DateTime(2024, 6, 1))];
    final q = Xirr.portfolioFlows(old, views(old), fx, now);
    expect(q.flows.first.amount, -100000000); // no rate that old: latest, flagged
    expect(q.todayRateUsed, isTrue);
  });
}
