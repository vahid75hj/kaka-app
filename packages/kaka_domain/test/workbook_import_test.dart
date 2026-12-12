import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

DateTime _jalali(int y, int m, int d) => DateTime(y + 621, m <= 9 ? m + 3 : m - 9, d); // rough, enough here

ImportContext _ctx({List<Account> accounts = const []}) => ImportContext(
  accounts: accounts,
  instruments: const [],
  platforms: const [],
  events: const [],
  transactions: const [],
  prices: const [],
  rates: const [],
  base: Currency.irr,
  defaultUnit: DisplayUnit.irt,
  jalali: _jalali,
);

void main() {
  test('both templates parse with no issues; README is ignored', () {
    final full = WorkbookImport.parse(ImportSchema.classify(ImportTemplates.full()), _ctx());
    expect(full.issues, isEmpty);
    expect(full.count(ImportSheet.accounts), 3);
    expect(full.count(ImportSheet.transactions), 3);
    expect(full.count(ImportSheet.trades), 3);
    expect(full.count(ImportSheet.prices), 1);
    expect(full.count(ImportSheet.rates), 1);
    expect(full.count(ImportSheet.people), 2);
    final simple = WorkbookImport.parse(ImportSchema.classify(ImportTemplates.simple()), _ctx());
    expect(simple.issues, isEmpty);
    expect(simple.count(ImportSheet.transactions), 3);
  });

  test('tab names: Persian or English, any case / spacing; unknown tabs ignored; single CSV = Transactions', () {
    expect(ImportSchema.sheetFor('fx RATES'), ImportSheet.rates);
    expect(ImportSchema.sheetFor('fx_rates'), ImportSheet.rates);
    expect(ImportSchema.sheetFor('حساب ها'), ImportSheet.accounts);
    expect(ImportSchema.sheetFor('حساب‌ها'), ImportSheet.accounts);
    expect(ImportSchema.sheetFor(' TRANSACTIONS '), ImportSheet.transactions);
    expect(ImportSchema.sheetFor('Notes'), isNull);
    final c = ImportSchema.classify({
      'Notes': [
        ['x'],
      ],
      'معاملات': [
        ['date'],
      ],
    });
    expect(c.keys, [ImportSheet.trades]);
    expect(
      ImportSchema.classify({
        'Sheet1': [
          ['date'],
        ],
      }).keys,
      [ImportSheet.transactions],
    );
  });

  test('Persian headers and digits, toman default, per-row errors with row numbers', () {
    final plan = WorkbookImport.parse({
      ImportSheet.transactions: [
        ['تاریخ', 'نوع', 'مبلغ', 'حساب', 'دسته'],
        ['۱۴۰۵/۰۷/۱۲', 'هزینه', '۳۵۰٬۰۰۰', 'ملت', 'خوراک'],
        ['bad', 'هزینه', '1', 'ملت', ''],
        ['2026-10-01', 'چیز', '1', 'ملت', ''],
        ['2026-10-01', 'درآمد', '0', 'ملت', ''],
      ],
      ImportSheet.trades: [
        ['date', 'kind', 'asset', 'quantity', 'total'],
        ['2026-10-01', 'buy', 'NOPE', '1', '10'],
      ],
    }, _ctx());
    final t = plan.records[ImportSheet.transactions]!.single;
    expect((t.values['amount']! as Money).minor, 3500000); // toman → rial
    expect(plan.issues.map((i) => '${i.sheet.name}:${i.row}:${i.code}'), [
      'transactions:3:bad_date',
      'transactions:4:bad_type',
      'transactions:5:bad_amount',
      'trades:2:unknown_asset',
    ]);
  });

  test('missing required column is reported once for the tab', () {
    final plan = WorkbookImport.parse({
      ImportSheet.prices: [
        ['date', 'asset'],
        ['2026-10-01', 'X'],
      ],
    }, _ctx());
    expect(plan.issues.single.code, 'missing_column');
  });
}
