import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaka_data/kaka_data.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/app/providers.dart';
import 'package:kaka_mobile/features/import/import_screen.dart' show jalaliToGregorian;
import 'package:kaka_mobile/features/import/workbook_import_screen.dart';
import 'package:kaka_mobile/features/import/xlsx_reader.dart';
import 'package:kaka_mobile/features/import/xlsx_writer.dart';
import 'package:kaka_mobile/l10n/gen/app_localizations.dart';
import 'package:kaka_mobile/theme/kaka_theme.dart';

ImportContext _empty() => ImportContext(
  accounts: const [],
  instruments: const [],
  platforms: const [],
  events: const [],
  transactions: const [],
  prices: const [],
  rates: const [],
  base: Currency.irr,
  defaultUnit: DisplayUnit.irt,
  jalali: jalaliToGregorian,
);

/// An .xlsx laid out the way Google Sheets "Download → .xlsx" writes it: absolute rel targets,
/// shared strings with rich-text runs, Persian tab names, a README tab first.
Uint8List _googleStyle() {
  final a = Archive();
  void add(String p, String s) {
    final b = utf8.encode(s);
    a.addFile(ArchiveFile(p, b.length, b));
  }

  add(
    'xl/workbook.xml',
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
        '<sheet name="README" sheetId="1" r:id="rId3"/><sheet name="تراکنش ها" sheetId="2" r:id="rId4"/><sheet name="fx RATES" sheetId="3" r:id="rId5"/></sheets></workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId3" Target="/xl/worksheets/sheet1.xml"/><Relationship Id="rId4" Target="/xl/worksheets/sheet2.xml"/><Relationship Id="rId5" Target="/xl/worksheets/sheet3.xml"/></Relationships>',
  );
  add(
    'xl/sharedStrings.xml',
    '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<si><t>hello</t></si><si><t>تاریخ</t></si><si><t>نوع</t></si><si><t>مبلغ</t></si><si><t>حساب</t></si>'
        '<si><r><t>هزی</t></r><r><rPr><b/></rPr><t>نه</t></r></si><si><t>ملت</t></si><si><t>ارز</t></si><si><t>نرخ</t></si><si><t>USD</t></si></sst>',
  );
  const ns = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';
  add(
    'xl/worksheets/sheet1.xml',
    '<worksheet $ns><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c></row></sheetData></worksheet>',
  );
  add(
    'xl/worksheets/sheet2.xml',
    '<worksheet $ns><sheetData><row r="1"><c r="A1" t="s"><v>1</v></c><c r="B1" t="s"><v>2</v></c><c r="C1" t="s"><v>3</v></c><c r="D1" t="s"><v>4</v></c></row>'
        '<row r="3"><c r="A3" t="s"><v>1</v></c><c r="B3" t="s"><v>5</v></c><c r="C3"><v>250000</v></c><c r="D3" t="s"><v>6</v></c></row>'
        '<row r="4"><c r="A4"><v>46000</v></c><c r="B4" t="s"><v>5</v></c><c r="C4"><v>-5</v></c><c r="D4" t="s"><v>6</v></c></row></sheetData></worksheet>',
  );
  add(
    'xl/worksheets/sheet3.xml',
    '<worksheet $ns><sheetData><row r="1"><c r="A1" t="s"><v>1</v></c><c r="B1" t="s"><v>7</v></c><c r="C1" t="s"><v>8</v></c></row>'
        '<row r="2"><c r="A2" t="inlineStr"><is><t>2026-10-01</t></is></c><c r="B2" t="s"><v>9</v></c><c r="C2"><v>105000</v></c></row></sheetData></worksheet>',
  );
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  test('written templates read back with every tab and parse with no issues', () {
    for (final t in [ImportTemplates.simple(), ImportTemplates.full()]) {
      final tabs = XlsxReader.readAll(XlsxWriter.write(t));
      expect(tabs.keys, t.keys);
      for (final k in t.keys) {
        expect(tabs[k]!.where((r) => r.isNotEmpty).toList(), t[k]!.where((r) => r.any((c) => c.isNotEmpty)).toList());
      }
      final plan = WorkbookImport.parse(ImportSchema.classify(tabs), _empty());
      expect(plan.issues, isEmpty);
      expect(plan.total, greaterThan(2));
    }
    // read() still returns the first tab without blank rows.
    expect(XlsxReader.read(XlsxWriter.write(ImportTemplates.simple())).first.first, startsWith('Kaka import'));
  });

  test('committed docs/import-templates files parse cleanly and are up to date', () {
    for (final (file, tpl) in [
      (ImportTemplates.simpleFile, ImportTemplates.simple()),
      (ImportTemplates.fullFile, ImportTemplates.full()),
    ]) {
      final tabs = XlsxReader.readAll(File('../../docs/import-templates/$file').readAsBytesSync());
      expect(tabs.keys, tpl.keys, reason: '$file is stale — run dart run tool/gen_import_templates.dart');
      for (final k in tpl.keys) {
        expect(tabs[k]!.where((r) => r.isNotEmpty).toList(), tpl[k]!.where((r) => r.any((c) => c.isNotEmpty)).toList());
      }
      expect(WorkbookImport.parse(ImportSchema.classify(tabs), _empty()).issues, isEmpty);
    }
  });

  test('Google Sheets-style file: all tabs read, Persian tab names, README ignored, real row numbers', () {
    final tabs = XlsxReader.readAll(_googleStyle());
    expect(tabs.keys, ['README', 'تراکنش ها', 'fx RATES']);
    final sheets = ImportSchema.classify(tabs);
    expect(sheets.keys.toSet(), {ImportSheet.transactions, ImportSheet.rates});
    final plan = WorkbookImport.parse(sheets, _empty());
    expect(plan.count(ImportSheet.rates), 1);
    // Row 3 has a header text as the date (bad); row 4 has a negative amount — both by sheet row number.
    expect(plan.issues.map((i) => '${i.row}:${i.code}'), ['3:bad_date', '4:bad_amount']);
  });

  testWidgets('Full workbook previews per tab, imports in one batch and Undo voids it', (tester) async {
    tester.view.physicalSize = const Size(640, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final db = KakaDatabase.inMemory();
    await tester.runAsync(() async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialSettingsProvider.overrideWithValue(AppSettings.defaultsFor('fa').copyWith(onboarded: true)),
        ],
      );
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: KakaTheme.build(Brightness.light, AppSettings.defaultsFor('fa').accent),
            home: WorkbookImportScreen(initialSheets: ImportTemplates.full()),
          ),
        ),
      );
      await settle();
      expect(find.text('معاملات'), findsOneWidget);
      expect(find.text('نرخ ارز'), findsOneWidget);
      expect(find.textContaining('ردیف'), findsNothing);
      final button = find.byKey(const Key('wb-import'));
      await tester.scrollUntilVisible(button, 300);
      await tester.tap(button);
      await settle();
      final ledger = container.read(ledgerProvider);
      final names = {for (final b in await ledger.watchBalances().first) b.account.name: b.balance.minor};
      expect(names['Sample Cash'], 17000000);
      expect(find.text('برگردون'), findsOneWidget);
      await tester.tap(find.text('برگردون'));
      await settle();
      final live = (await container.read(transactionRepositoryProvider).watchRecent(limit: 1000).first).where(
        (t) => !t.isVoided,
      );
      expect(live, isEmpty);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
      await db.close();
    });
  });
}
