import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/assets/portfolio_report_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('portfolio report shows this month\'s buys and sales; CSV has every event ($lang)', (tester) async {
      tester.view.physicalSize = const Size(640, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final db = KakaDatabase.inMemory();
      await tester.runAsync(() async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialSettingsProvider.overrideWithValue(AppSettings.defaultsFor(lang).copyWith(onboarded: true)),
          ],
        );
        final cur = container.read(settingsProvider).baseUnit.currency;
        final portfolio = container.read(portfolioServiceProvider);
        await portfolio.saveInstrument(
          const Instrument(
            id: 'coin',
            assetClass: AssetClass.coin,
            nameFa: 'سکه امامی',
            nameEn: 'Emami coin',
            unitFa: 'عدد',
            unitEn: 'pcs',
            qtyScale: 0,
            symbol: 'EMAMI',
          ),
        );
        final now = DateTime.now();
        await portfolio.record(instrumentId: 'coin', kind: EventKind.buy, currency: cur, qty: 2, gross: 2000, at: now);
        await portfolio.record(instrumentId: 'coin', kind: EventKind.sell, currency: cur, qty: 1, gross: 1300, at: now);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: Locale(lang),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: KakaTheme.build(Brightness.light, AppSettings.defaultsFor(lang).accent),
              home: const PortfolioReportScreen(),
            ),
          ),
        );
        Future<void> settle() async {
          for (var i = 0; i < 8; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await settle();
        final l = lookupAppLocalizations(Locale(lang));
        final f = container.read(formatProvider);
        expect(tester.takeException(), isNull);
        expect(find.text(lang == 'fa' ? 'سکه امامی' : 'Emami coin'), findsOneWidget);
        expect(find.text(f.money(Money(300, cur), signed: true)), findsNWidgets(2)); // realized: total + row
        expect(find.text(l.exportEventsCsv), findsOneWidget);

        await tester.tap(find.byTooltip(l.previousMonth));
        await settle();
        expect(find.text(l.noPortfolioActivity), findsOneWidget);

        final csv = buildEventsCsv(container);
        expect(csv.trim().split('\r\n'), hasLength(3));
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
