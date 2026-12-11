import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

Instrument inst(String id, String sym, {int scale = 3}) => Instrument(
  id: id,
  assetClass: AssetClass.metal,
  nameFa: id,
  nameEn: id,
  unitFa: 'g',
  unitEn: 'g',
  qtyScale: scale,
  symbol: sym,
);

PriceQuote q(String inst, Money p, DateTime d, {String source = 'manual'}) =>
    PriceQuote(id: '$inst$d$source', instrumentId: inst, price: p, asOf: d, source: source);

void main() {
  final oz = inst('oz', 'XAU');
  final g18 = inst('g18', 'G18');
  final usdRate = ExchangeRate(
    id: 'r',
    currency: Currency.usd,
    base: Currency.irr,
    date: DateTime(2026, 12, 9),
    rate: Decimal.parse('1000000'),
  );
  final fx = CurrencyConverter(Currency.irr, [usdRate]);

  Map<String, FormulaResult> run(List<PriceFormula> f, List<PriceQuote> prices, {List<Instrument>? instruments}) =>
      PriceFormulas.evaluateAll(formulas: f, instruments: instruments ?? [oz, g18], prices: prices, fx: fx);

  test('18k gram from ounce × dollar rate, exact and dated by the oldest leg', () {
    final r = run(
      [const PriceFormula(instrumentId: 'g18', expr: 'XAU * 0.75 / 31.1034768 * USD', currency: Currency.irr)],
      [q('oz', const Money(265000, Currency.usd), DateTime(2026, 12, 11))],
    )['g18']!;
    expect(r.ok, isTrue);
    // 2650 × 0.75 / 31.1034768 × 1,000,000 = 63,899,608.805… → 63,899,609 IRR
    expect(r.price, const Money(63899609, Currency.irr));
    expect(r.asOf, DateTime(2026, 12, 9));
    expect(r.legs, ['XAU', 'USD']);
  });

  test('Persian digits and × ÷ are accepted', () {
    final r = run(
      [const PriceFormula(instrumentId: 'g18', expr: 'xau × ۰٫۵ ÷ ۲', currency: Currency.usd)],
      [q('oz', const Money(200000, Currency.usd), DateTime(2026, 12, 11))],
    )['g18']!;
    expect(r.price, const Money(50000, Currency.usd));
  });

  test('a missing leg gives no price instead of a guess', () {
    final r = run(
      [const PriceFormula(instrumentId: 'g18', expr: 'XAU * EUR', currency: Currency.irr)],
      [q('oz', const Money(1, Currency.usd), DateTime(2026))],
    )['g18']!;
    expect(r.ok, isFalse);
    expect(r.problem.toString(), 'missing:EUR');
    expect(
      run([const PriceFormula(instrumentId: 'g18', expr: 'XAU', currency: Currency.irr)], [])['g18']!.problem!.code,
      'missing',
    );
  });

  test('unknown tokens, syntax errors, constants-only and division by zero fail', () {
    String code(String e) => run(
      [PriceFormula(instrumentId: 'g18', expr: e, currency: Currency.usd)],
      [q('oz', const Money(100, Currency.usd), DateTime(2026))],
    )['g18']!.problem!.code;
    expect(code('FOO * 2'), 'unknown');
    expect(code('XAU * '), 'syntax');
    expect(code('XAU + 1'), 'syntax');
    expect(code('2 * 3'), 'missing');
    expect(code('XAU / 0'), 'div_zero');
  });

  test('chains work, cycles are refused, old derived quotes are not inputs', () {
    final a = inst('a', 'A'), b = inst('b', 'B');
    final chain = run(
      [
        const PriceFormula(instrumentId: 'a', expr: 'XAU * 2', currency: Currency.usd),
        const PriceFormula(instrumentId: 'b', expr: 'A * 3', currency: Currency.usd),
      ],
      [
        q('oz', const Money(100, Currency.usd), DateTime(2026)),
        q('a', const Money(999, Currency.usd), DateTime(2027), source: 'formula'),
      ],
      instruments: [oz, a, b],
    );
    expect(chain['a']!.price, const Money(200, Currency.usd));
    expect(chain['b']!.price, const Money(600, Currency.usd));

    final cyc = run(
      [
        const PriceFormula(instrumentId: 'a', expr: 'B * 2', currency: Currency.usd),
        const PriceFormula(instrumentId: 'b', expr: 'A * 3', currency: Currency.usd),
      ],
      [],
      instruments: [a, b],
    );
    expect(cyc['a']!.problem!.code, 'cycle');
    expect(cyc['b']!.problem!.code, 'cycle');
  });

  test('disabled formulas are skipped', () {
    expect(
      run([const PriceFormula(instrumentId: 'g18', expr: 'XAU', currency: Currency.usd, enabled: false)], []),
      isEmpty,
    );
  });
}
