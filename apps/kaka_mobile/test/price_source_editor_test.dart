import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/assets/price_source_editor_screen.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';
import 'package:kaka_prices/kaka_prices.dart';

void main() {
  for (final lang in ['fa', 'en']) {
    testWidgets('create a JSON price source, test it, save it ($lang)', (tester) async {
      tester.view.physicalSize = const Size(640, 2600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('kaka_src');
      addTearDown(() => dir.deleteSync(recursive: true));
      final db = KakaDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialSettingsProvider.overrideWithValue(AppSettings.defaultsFor(lang).copyWith(onboarded: true)),
        ],
      );
      await tester.runAsync(() async {
        Uri? asked;
        final client = MockClient((req) async {
          asked = req.url;
          return http.Response('{"data":{"btc":{"price":"65000.5"}}}', 200);
        });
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
              home: PriceSourceEditorScreen(fetcherFactory: () => PriceFetcher(client: client)),
            ),
          ),
        );
        Future<void> settle() async {
          for (var i = 0; i < 8; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            await tester.pump();
          }
        }

        await settle();
        final fields = find.byType(TextField);
        // name en, name fa, url, json path, date path, quote, notes, symbol
        await tester.enterText(fields.at(0), 'My API');
        await tester.enterText(fields.at(2), 'ftp://bad');
        await tester.enterText(fields.at(3), r'$.data.{sym}.price');
        final l = lookupAppLocalizations(Locale(lang));
        await tester.tap(find.text(l.save));
        await settle();
        expect(find.text(l.priceSourceErr('url_scheme')), findsOneWidget);

        await tester.enterText(fields.at(2), 'https://api.example.com/p?s={sym}');
        await tester.enterText(fields.at(7), 'btc');
        await tester.tap(find.text(l.priceSourceTest));
        await settle();
        expect(asked.toString(), 'https://api.example.com/p?s=btc', reason: 'only the symbol is sent');
        expect(find.textContaining(l.pricePreviewTitle), findsOneWidget);

        await tester.tap(find.text(l.save));
        await settle();
        final saved = await DriftUserPriceSourceStore(db).getAll();
        final src = PriceCatalog.parse(saved.single.$2).sources.single;
        expect(
          (src.id, src.kind, src.extract, src.builtin),
          ('user_my_api', PriceSourceKind.httpJson, r'$.data.{sym}.price', false),
        );
        expect(
          await container.read(portfolioRepositoryProvider).watchPrices().first,
          isEmpty,
          reason: 'testing never stores a quote',
        );

        await tester.pumpWidget(const SizedBox());
        container.dispose();
        await tester.pump(Duration.zero);
        await db.close();
      });
    });
  }
}
