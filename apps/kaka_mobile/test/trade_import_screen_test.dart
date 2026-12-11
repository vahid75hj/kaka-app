import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/assets/trade_import_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('trade CSV import previews, skips duplicates, imports a batch and undoes it ($lang)', (tester) async {
      tester.view.physicalSize = const Size(640, 2400);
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
        final portfolio = container.read(portfolioServiceProvider);
        await portfolio.saveInstrument(
          const Instrument(
            id: 'btc',
            assetClass: AssetClass.crypto,
            nameFa: 'بیت‌کوین',
            nameEn: 'Bitcoin',
            unitFa: '',
            unitEn: '',
            qtyScale: 8,
            symbol: 'BTC',
          ),
        );
        await portfolio.record(
          instrumentId: 'btc',
          kind: EventKind.buy,
          currency: Currency.usd,
          qty: 200000,
          gross: 19000,
          at: DateTime(2026, 10, 1, 9),
        );
        final table = CsvReader.parse(
          'date,side,pair,qty,total,currency\n'
          '2026-10-01,buy,BTCUSDT,0.002,190,USD\n'
          '2026-10-03,buy,BTC/USDT,0.001,100,USD\n'
          '2026-10-05,sell,BTC,0.0005,60,USD\n'
          '2026-10-06,buy,DOGE,1,1,USD\n',
        );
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
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => TradeImportScreen(initialTable: table)),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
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
        await tester.tap(find.text('open'));
        await settle();
        final l = lookupAppLocalizations(Locale(lang));
        final f = container.read(formatProvider);
        expect(tester.takeException(), isNull);
        expect(find.text(f.digits(l.tradeImportReady('2'))), findsOneWidget);
        expect(find.text(f.digits(l.tradeImportDuplicates('1'))), findsOneWidget);
        expect(find.textContaining(f.digits(l.tradeImportErrors('1'))), findsOneWidget);

        final button = find.text(f.digits(l.tradeImportDo('2')));
        await tester.scrollUntilVisible(button, 300, scrollable: find.byType(Scrollable).first);
        await settle();
        await tester.tap(button);
        await settle();
        final repo = container.read(portfolioRepositoryProvider);
        final imported = (await repo.events()).where((e) => e.source.startsWith('import:')).toList();
        expect(imported, hasLength(2));
        expect(find.text(f.digits(l.tradeImportDone('2'))), findsOneWidget);

        expect(await portfolio.voidBySource(imported.first.source), 2);
        final live = (await repo.events()).where((e) => !e.isVoided).toList();
        expect(live, hasLength(1)); // only the original buy
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
