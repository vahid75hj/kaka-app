import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

const _coin = Instrument(
  id: 'coin',
  assetClass: AssetClass.coin,
  nameFa: 'سکه امامی',
  nameEn: 'Emami coin',
  unitFa: 'عدد',
  unitEn: 'pcs',
  qtyScale: 0,
  symbol: 'EMAMI',
);
const _btc = Instrument(
  id: 'btc',
  assetClass: AssetClass.crypto,
  nameFa: 'بیت‌کوین',
  nameEn: 'Bitcoin',
  unitFa: '',
  unitEn: '',
  qtyScale: 8,
  symbol: 'BTC',
);

PortfolioEvent _e(
  String id,
  String inst,
  EventKind k,
  DateTime at, {
  int qty = 0,
  int? gross,
  int fee = 0,
  Currency cur = Currency.irr,
  DateTime? voided,
  String note = '',
}) => PortfolioEvent(
  id: id,
  instrumentId: inst,
  kind: k,
  at: at,
  currency: cur,
  qty: qty,
  gross: gross,
  fee: fee,
  voidedAt: voided,
  note: note,
);

void main() {
  final events = [
    _e('a', 'coin', EventKind.buy, DateTime(2026, 9, 10), qty: 2, gross: 2000, fee: 20),
    _e('b', 'coin', EventKind.sell, DateTime(2026, 10, 5), qty: 1, gross: 1300, fee: 10),
    _e('c', 'coin', EventKind.buy, DateTime(2026, 10, 20), qty: 1, gross: 1100),
    _e('x', 'coin', EventKind.buy, DateTime(2026, 10, 21), qty: 9, gross: 9, voided: DateTime(2026, 10, 22)),
    _e('d', 'btc', EventKind.buy, DateTime(2026, 10, 2), qty: 100000, gross: 5000, cur: Currency.usd),
    _e('e', 'coin', EventKind.income, DateTime(2026, 10, 30), gross: 40),
  ];

  test('month report: buys, sales, income, fees and realized gain; voided ignored', () {
    final fx = CurrencyConverter(Currency.irr, const []);
    final r = PortfolioMonthReport.build(
      [_coin, _btc],
      events,
      fx,
      from: DateTime(2026, 10, 1),
      to: DateTime(2026, 11, 1),
    );
    final coin = r.rows.firstWhere((x) => x.instrument.id == 'coin');
    expect((coin.bought, coin.sold, coin.income, coin.fees, coin.events), (1100, 1300, 40, 10, 3));
    // Average cost 1000 per coin: sold for 1300 → realized 300.
    expect(coin.realized, 300);
    expect(r.realized, 300);
    // USD buy has no rate: listed, not silently converted.
    expect(r.unconverted.single, const Money(5000, Currency.usd));

    final sept = PortfolioMonthReport.build(
      [_coin, _btc],
      events,
      fx,
      from: DateTime(2026, 9, 1),
      to: DateTime(2026, 10, 1),
    );
    expect((sept.bought, sept.realized, sept.fees), (2000, 0, 20));
  });

  test('events CSV: exact decimals, voided marked, formulas neutralized', () {
    final csv = PortfolioEventCsv.build(
      [...events, _e('f', 'coin', EventKind.buy, DateTime(2026, 11, 1), qty: 1, gross: 1, note: '=HYPERLINK("x")')],
      {'coin': _coin, 'btc': _btc},
      const {},
      persian: true,
    );
    expect(csv.startsWith('\ufeffdate,kind,asset'), isTrue);
    final lines = csv.trim().split('\r\n');
    expect(lines, hasLength(8));
    expect(lines[5], contains('بیت‌کوین,BTC,,0.001,50.00,,,USD'));
    expect(lines[4], contains(',yes,x'));
    expect(lines.last, contains("\"'=HYPERLINK(\"\"x\"\")\""));
  });

  test('month report converts at the rate on/before each event', () {
    final fx = CurrencyConverter(Currency.irr, [
      ExchangeRate(
        id: 'a',
        currency: Currency.usd,
        base: Currency.irr,
        date: DateTime(2026, 9, 1),
        rate: Decimal.parse('900000'),
      ),
      ExchangeRate(
        id: 'b',
        currency: Currency.usd,
        base: Currency.irr,
        date: DateTime(2026, 12, 1),
        rate: Decimal.parse('1100000'),
      ),
    ]);
    final r = PortfolioMonthReport.build(
      [_coin, _btc],
      events,
      fx,
      from: DateTime(2026, 10, 1),
      to: DateTime(2026, 11, 1),
    );
    final btc = r.rows.firstWhere((x) => x.instrument.id == 'btc');
    expect(btc.bought, 45000000); // $50.00 at 900,000 (rate of 1 Sep), not today's 1,100,000
    expect(r.unconverted, isEmpty);
    expect(r.todayRateUsed, isFalse);
  });
}
