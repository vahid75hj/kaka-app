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

DateTime _jalali(int y, int m, int d) => DateTime(2026, 10, 23); // 1405/08/01 only, enough here

void main() {
  test('detects English and Persian headers', () {
    expect(
      TradeImport.read(
        CsvReader.parse('تاریخ,نوع,نماد,تعداد,قیمت,کارمزد\n1405/08/01,خرید,سکه امامی,۲,۹۰٬۰۰۰٬۰۰۰,۱۰۰٬۰۰۰'),
        TradeMapping.detect(['تاریخ', 'نوع', 'نماد', 'تعداد', 'قیمت', 'کارمزد']),
        const [_coin, _btc],
        defaultCurrency: Currency.irr,
        unitFor: (c) => c == Currency.irr ? DisplayUnit.irt : DisplayUnit.of(c),
        jalali: _jalali,
      ).rows.single.total,
      1800000000, // 2 × 90,000,000 toman in rial
    );
    final m = TradeMapping.detect(['Date(UTC)', 'Pair', 'Side', 'Executed', 'Price', 'Total', 'Fee']);
    expect(m.isValid, isTrue);
    expect(m.columns[TradeField.asset], 1);
    expect(m.columns[TradeField.total], 5);
  });

  test('reads an exchange export: pairs, units, errors, skipped kinds', () {
    const csv =
        'date,side,pair,qty,total,fee,currency\n'
        '2026-10-01,BUY,BTCUSDT,0.002,190,0.19,USD\n'
        '2026-10-05,sell,BTC/USDT,0.001,100,,USD\n'
        '2026-10-06,giftIn,BTC,0.1,1,,USD\n'
        '2026-10-07,buy,DOGE,10,5,,USD\n'
        'not-a-date,buy,BTC,1,1,,USD\n'
        '2026-10-08,hold,BTC,1,1,,USD\n'
        '2026-10-09,buy,EMAMI,1,90000000,,IRT\n';
    final table = CsvReader.parse(csv);
    final r = TradeImport.read(
      table,
      TradeMapping.detect(table.first),
      const [_coin, _btc],
      defaultCurrency: Currency.irr,
      unitFor: DisplayUnit.of,
      jalali: _jalali,
    );
    expect(r.rows, hasLength(3));
    final buy = r.rows.first;
    expect(
      (buy.side, buy.instrument.id, buy.qty, buy.total, buy.fee, buy.currency),
      (EventKind.buy, 'btc', 200000, 19000, 19, Currency.usd),
    );
    expect(r.rows[1].side, EventKind.sell);
    expect((r.rows[2].currency, r.rows[2].total), (Currency.irr, 900000000));
    expect(r.skipped, 1);
    expect(r.errors, {5: TradeLineError.asset, 6: TradeLineError.date, 7: TradeLineError.side});
  });

  test('duplicates are counted against live events only', () {
    final row = TradeRow(
      line: 2,
      date: DateTime(2026, 10, 1, 12),
      side: EventKind.buy,
      instrument: _btc,
      qty: 200000,
      total: 19000,
      currency: Currency.usd,
    );
    PortfolioEvent ev(String id, {DateTime? voided}) => PortfolioEvent(
      id: id,
      instrumentId: 'btc',
      kind: EventKind.buy,
      at: DateTime(2026, 10, 1, 9),
      currency: Currency.usd,
      qty: 200000,
      gross: 19000,
      voidedAt: voided,
    );
    final out = TradeImport.markDuplicates([row, row, row], [ev('a'), ev('v', voided: DateTime(2026, 10, 2))]);
    expect([for (final r in out) r.duplicate], [true, false, false]);
  });
}
