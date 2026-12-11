import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/assets/formula_prices.dart';

void main() {
  test('a new exchange rate re-derives composite prices; a missing rate derives nothing', () async {
    final dir = Directory.systemTemp.createTempSync('kaka_formula');
    addTearDown(() => dir.deleteSync(recursive: true));
    final db = KakaDatabase.open(File('${dir.path}/l.db'), key: 'k');
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(AppSettings.defaultsFor('en').copyWith(onboarded: true)),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final base = container.read(settingsProvider).baseUnit.currency;
    final svc = container.read(portfolioServiceProvider);
    Instrument inst(String id, String sym) => Instrument(
      id: id,
      assetClass: AssetClass.metal,
      nameFa: id,
      nameEn: id,
      unitFa: 'g',
      unitEn: 'g',
      qtyScale: 3,
      symbol: sym,
    );
    await svc.saveInstrument(inst('oz', 'XAU'));
    await svc.saveInstrument(inst('g', 'G'));
    await svc.setPrice('oz', const Money(200000, Currency.usd), DateTime(2026, 12, 11));
    await container
        .read(priceFormulaStoreProvider)
        .upsert(PriceFormula(instrumentId: 'g', expr: 'XAU / 2 * EUR', currency: base));

    expect(await recomputeFormulaPricesWith(container.read), 0, reason: 'no EUR rate yet');

    final rates = container.read(exchangeRateRepositoryProvider);
    await rates.upsert(
      ExchangeRate(
        id: 'r1',
        currency: Currency.eur,
        base: base,
        date: DateTime(2026, 12, 11),
        rate: Decimal.parse('10'),
      ),
    );
    expect(await recomputeFormulaPricesWith(container.read), 1);
    final prices = await container.read(portfolioRepositoryProvider).watchPrices().first;
    final g = PortfolioValuation.latestPrices(prices)['g']!;
    expect(g.source, 'formula');
    // 2000 (oz) / 2 × 10 = 10000 base major units
    expect(g.price, Money(10000 * BigInt.from(10).pow(base.storageScale).toInt(), base));

    await rates.upsert(
      ExchangeRate(
        id: 'r1',
        currency: Currency.eur,
        base: base,
        date: DateTime(2026, 12, 11),
        rate: Decimal.parse('20'),
      ),
    );
    await recomputeFormulaPricesWith(container.read);
    final again = PortfolioValuation.latestPrices(
      await container.read(portfolioRepositoryProvider).watchPrices().first,
    );
    expect(again['g']!.price.minor, 2 * g.price.minor, reason: 'same day: replaced, not duplicated');
  });
}
