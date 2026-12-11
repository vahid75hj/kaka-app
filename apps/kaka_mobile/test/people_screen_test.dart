import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/core/money_input.dart';
import 'package:kaka_mobile/features/people/people_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('people screen lists who owes whom, and settling records a payment ($lang)', (tester) async {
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
        final ledger = container.read(ledgerProvider);
        final bank = await ledger.createAccount(
          name: 'Bank',
          type: AccountType.asset,
          currency: cur,
          openingBalance: Money(1000000, cur),
        );
        final debts = container.read(debtServiceProvider);
        final ali = await debts.open(
          person: 'Ali',
          role: AccountRole.receivable,
          currency: cur,
          amount: Money(300000, cur),
          cash: bank,
        );
        await debts.open(person: 'Sara', role: AccountRole.payable, currency: cur, amount: Money(50000, cur));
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
              home: const PeopleScreen(),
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
        expect(find.text('Ali'), findsOneWidget);
        expect(find.text('Sara'), findsOneWidget);
        expect(find.text(l.debtTheyOwe), findsOneWidget);

        await tester.tap(find.text('Ali'));
        await settle();
        await tester.tap(find.text(l.debtGotBack));
        await settle();
        final f = container.read(formatProvider);
        await tester.enterText(find.byType(TextField).first, f.digits('1000'));
        await tester.tap(find.byType(DropdownButtonFormField<Account?>));
        await settle();
        await tester.tap(find.text('Bank').last);
        await settle();
        await tester.tap(find.text(l.save));
        await settle();
        final bal = {for (final b in await ledger.watchBalances().first) b.account.id: b.balance.minor};
        expect(bal[ali.id], 300000 - parseUserMoney(f, '1000', cur).minor);
        expect(bal[bank.id], 1000000 - 300000 + parseUserMoney(f, '1000', cur).minor);
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
