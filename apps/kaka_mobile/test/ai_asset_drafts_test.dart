import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/ai/ai_config.dart';
import 'package:kaka_mobile/features/queue/queue_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('AI trade and price drafts wait in Questions until the user confirms ($lang)', (tester) async {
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
        final runner = container.read(toolRunnerProvider);
        final big = cur == Currency.irr ? '950000000' : '950';
        final p = await runner.call('record_price', {
          'instrument': 'EMAMI',
          'price': big,
          'currency': cur.code,
          'user_text': 'coin is $big today',
        });
        expect(p['status'], 'pending_user_approval');
        final t = await runner.call('draft_trade', {
          'side': 'buy',
          'instrument': 'Emami',
          'quantity': '2',
          'total': cur == Currency.irr ? '1800000000' : '1800',
          'currency': cur.code,
        });
        expect(t['status'], 'pending_user_approval');
        // Nothing recorded yet.
        expect(await container.read(portfolioRepositoryProvider).watchPrices().first, isEmpty);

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
              home: const QueueScreen(),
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
        expect(tester.takeException(), isNull);
        expect(find.text(l.draftSavePrice), findsOneWidget);
        expect(find.text(l.draftReviewTrade), findsOneWidget);

        await tester.tap(find.text(l.draftSavePrice));
        await settle();
        final prices = await container.read(portfolioRepositoryProvider).watchPrices().first;
        expect(prices.single.price.minor, int.parse(big) * (cur == Currency.irr ? 1 : 100));
        expect(find.text(l.draftSavePrice), findsNothing);

        await tester.tap(find.text(l.draftReviewTrade));
        await settle();
        final f = container.read(formatProvider);
        expect(find.widgetWithText(TextField, f.digits('2')), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle();
        // Backing out keeps the draft for later.
        expect(find.text(l.draftReviewTrade), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
