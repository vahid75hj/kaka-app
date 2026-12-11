import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/core/money_input.dart';
import 'package:kaka_mobile/features/assets/event_form_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('buy form pre-fills the fee from the platform profile until edited ($lang)', (tester) async {
      tester.view.physicalSize = const Size(640, 2000);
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
        final svc = container.read(portfolioServiceProvider);
        await svc.saveInstrument(
          InstrumentCatalog.entries.firstWhere((e) => e.id == 'coin_emami').toInstrument('coin'),
        );
        final p = await svc.savePlatform(name: 'Broker', kind: PlatformKind.broker, buyFeePpm: 5000);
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
              home: EventFormScreen(kind: EventKind.buy, instrumentId: 'coin', platformId: p.id),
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
        expect(tester.takeException(), isNull);
        final f = container.read(formatProvider);
        final cur = container.read(settingsProvider).baseUnit.currency;
        final l = lookupAppLocalizations(Locale(lang));
        final totalField = find.byWidgetPredicate(
          (w) => w is TextField && (w.decoration?.labelText ?? '').startsWith(l.totalPaidInclFees),
        );
        final feeField = find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == l.feeOptional);
        expect(totalField, findsOneWidget);
        await tester.enterText(totalField, '1000000');
        await settle();
        final fee = tester.widget<TextField>(feeField).controller!.text;
        final total = parseUserMoney(f, '1000000', cur).minor;
        expect(parseUserMoney(f, fee, cur).minor, FeeProfile.feeFor(total, 5000));
        expect(find.textContaining(f.digits('0.5')), findsWidgets);

        // Once the user edits the fee, changing the total no longer overwrites it.
        await tester.enterText(feeField, '7');
        await settle();
        await tester.enterText(totalField, '2000000');
        await settle();
        expect(tester.widget<TextField>(feeField).controller!.text, '7');

        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
