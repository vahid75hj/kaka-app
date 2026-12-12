import '../format/digits.dart';

/// Sheets (tabs) of a Kaka import workbook, in the order they are applied.
enum ImportSheet { rates, accounts, categories, platforms, assets, people, transactions, transfers, trades, prices }

/// One column: an id and the header names accepted for it (English and Persian).
class ImportColumn {
  const ImportColumn(this.id, this.names, {this.required = false});
  final String id;
  final List<String> names;
  final bool required;
}

/// Sheet layout shared by the importer, the templates and the docs.
abstract final class ImportSchema {
  static const sheetNames = {
    ImportSheet.accounts: ['Accounts', 'حساب‌ها'],
    ImportSheet.categories: ['Categories', 'دسته‌ها'],
    ImportSheet.transactions: ['Transactions', 'تراکنش‌ها'],
    ImportSheet.transfers: ['Transfers', 'انتقال‌ها'],
    ImportSheet.platforms: ['Platforms', 'پلتفرم‌ها'],
    ImportSheet.assets: ['Assets', 'Instruments', 'دارایی‌ها'],
    ImportSheet.trades: ['Trades', 'Asset events', 'معاملات', 'رویدادهای دارایی'],
    ImportSheet.prices: ['Prices', 'قیمت‌ها'],
    ImportSheet.rates: ['FX rates', 'Rates', 'Exchange rates', 'نرخ ارز', 'نرخ‌ها'],
    ImportSheet.people: ['People', 'اشخاص', 'طلب و بدهی'],
  };

  static const _date = ImportColumn('date', ['date', 'تاریخ'], required: true);
  static const _currency = ImportColumn('currency', ['currency', 'ارز']);
  static const _note = ImportColumn('note', ['note', 'توضیح', 'توضیحات']);
  static const _name = ImportColumn('name', ['name', 'نام'], required: true);

  static const columns = {
    ImportSheet.accounts: [
      _name,
      ImportColumn('type', ['type', 'نوع']),
      _currency,
      ImportColumn('opening_balance', ['opening balance', 'موجودی اولیه']),
    ],
    ImportSheet.categories: [
      _name,
      ImportColumn('type', ['type', 'نوع'], required: true),
    ],
    ImportSheet.transactions: [
      _date,
      ImportColumn('type', ['type', 'نوع'], required: true),
      ImportColumn('amount', ['amount', 'مبلغ'], required: true),
      ImportColumn('account', ['account', 'حساب'], required: true),
      ImportColumn('category', ['category', 'دسته']),
      ImportColumn('to_account', ['to account', 'به حساب']),
      _currency,
      _note,
    ],
    ImportSheet.transfers: [
      _date,
      ImportColumn('from_account', ['from account', 'از حساب'], required: true),
      ImportColumn('to_account', ['to account', 'به حساب'], required: true),
      ImportColumn('amount', ['amount', 'مبلغ'], required: true),
      _currency,
      _note,
    ],
    ImportSheet.platforms: [
      _name,
      ImportColumn('kind', ['kind', 'نوع']),
      ImportColumn('buy_fee', ['buy fee %', 'کارمزد خرید ٪']),
      ImportColumn('sell_fee', ['sell fee %', 'کارمزد فروش ٪']),
    ],
    ImportSheet.assets: [
      ImportColumn('symbol', ['symbol', 'نماد'], required: true),
      ImportColumn('name_en', ['name (en)', 'name', 'نام انگلیسی']),
      ImportColumn('name_fa', ['name (fa)', 'نام فارسی']),
      ImportColumn('class', ['class', 'گروه']),
      ImportColumn('unit', ['unit', 'واحد']),
      ImportColumn('decimals', ['decimals', 'رقم اعشار']),
      ImportColumn('quote_currency', ['quote currency', 'ارز قیمت']),
    ],
    ImportSheet.trades: [
      _date,
      ImportColumn('kind', ['kind', 'type', 'نوع'], required: true),
      ImportColumn('asset', ['asset', 'symbol', 'دارایی', 'نماد'], required: true),
      ImportColumn('quantity', ['quantity', 'qty', 'مقدار', 'تعداد']),
      ImportColumn('total', ['total', 'مبلغ کل']),
      ImportColumn('fee', ['fee', 'کارمزد']),
      ImportColumn('cost', ['cost', 'بها']),
      ImportColumn('platform', ['platform', 'پلتفرم']),
      ImportColumn('cash_account', ['cash account', 'حساب پول']),
      _currency,
      _note,
    ],
    ImportSheet.prices: [
      _date,
      ImportColumn('asset', ['asset', 'symbol', 'دارایی', 'نماد'], required: true),
      ImportColumn('price', ['price', 'unit price', 'قیمت', 'قیمت واحد'], required: true),
      _currency,
    ],
    ImportSheet.rates: [
      _date,
      ImportColumn('currency', ['currency', 'ارز'], required: true),
      ImportColumn('rate', ['rate', 'نرخ'], required: true),
    ],
    ImportSheet.people: [
      ImportColumn('name', ['name', 'person', 'نام', 'شخص'], required: true),
      ImportColumn('direction', ['direction', 'جهت'], required: true),
      ImportColumn('amount', ['amount', 'مبلغ'], required: true),
      _currency,
      ImportColumn('date', ['date', 'تاریخ']),
      _note,
    ],
  };

  /// Case-, digit-, ZWNJ- and space-insensitive key (also Arabic ي/ك → Persian ی/ک).
  static String norm(String s) => Digits.normalize(s)
      .trim()
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll(RegExp(r'[\s\u200c\u200f\u200e_\-]+'), ' ')
      .trim();

  static String _compact(String s) => norm(s).replaceAll(' ', '');

  /// The sheet a tab name means, ignoring case, spaces, `_`, `-` and ZWNJ.
  static ImportSheet? sheetFor(String name) {
    final n = _compact(name);
    for (final e in sheetNames.entries) {
      if (e.value.any((s) => _compact(s) == n)) return e.key;
    }
    return null;
  }

  /// Known tabs by name (unknown ones such as README are ignored). A single
  /// unnamed table (CSV, or a one-tab workbook) is read as Transactions.
  static Map<ImportSheet, List<List<String>>> classify(Map<String, List<List<String>>> sheets) {
    final out = <ImportSheet, List<List<String>>>{};
    for (final e in sheets.entries) {
      final k = sheetFor(e.key);
      if (k != null) out.putIfAbsent(k, () => e.value);
    }
    if (out.isEmpty && sheets.length == 1) out[ImportSheet.transactions] = sheets.values.first;
    return out;
  }

  /// Column index per id from a header row; unknown headers ignored.
  static Map<String, int> mapHeader(ImportSheet sheet, List<String> header) {
    final out = <String, int>{};
    final keys = [for (final h in header) _compact(h)];
    for (final c in columns[sheet]!) {
      for (var i = 0; i < keys.length; i++) {
        if (!out.containsValue(i) && c.names.any((n) => _compact(n) == keys[i])) {
          out[c.id] = i;
          break;
        }
      }
    }
    return out;
  }
}
