import 'import_schema.dart';

/// The downloadable sample workbooks: tab name → rows (header, `#` hint row, fake examples).
/// Tabs not listed in [ImportSchema.sheetNames] (README) are ignored by the importer.
abstract final class ImportTemplates {
  static const readmeTab = 'README';

  static const _readme = [
    ['Kaka import — راهنمای ورود اطلاعات'],
    [''],
    [
      'EN: Keep the tab names and the header row (Persian or English headers both work). Delete the example rows, then add yours.',
    ],
    [
      'FA: نام تب‌ها و ردیف سرستون را نگه دار (سرستون فارسی یا انگلیسی هر دو قبول است). ردیف‌های نمونه را پاک کن و اطلاعات خودت را بنویس.',
    ],
    [
      'Rows whose first cell starts with # are hints and are skipped. / ردیفی که خانهٔ اولش با # شروع شود راهنماست و خوانده نمی‌شود.',
    ],
    [
      'Dates: 2026-10-23, 2026/10/23 14:05, 23/10/2026 or Jalali 1405/08/01. Excel date cells work too. / تاریخ میلادی یا شمسی، یا خانهٔ تاریخ اکسل.',
    ],
    [
      'Numbers: 1250000, 1,250,000, ۱٬۲۵۰٬۰۰۰ or 12.5. Amounts are positive; the type column says the direction. / عدد با ارقام فارسی یا انگلیسی؛ مبلغ همیشه مثبت است.',
    ],
    [
      'Currency: ISO code (USD, EUR, IRR = rial) or IRT / تومان. Empty = the app currency as shown in Kaka (toman if you use toman). / ارز خالی یعنی واحد نمایش برنامه.',
    ],
    [
      'Any subset of tabs works; tabs are applied in this order: FX rates, Accounts, Categories, Platforms, Assets, People, Transactions, Transfers, Trades, Prices.',
    ],
    [
      'هر تعداد از تب‌ها کافی است؛ ترتیب ورود: نرخ ارز، حساب‌ها، دسته‌ها، پلتفرم‌ها، دارایی‌ها، اشخاص، تراکنش‌ها، انتقال‌ها، معاملات، قیمت‌ها.',
    ],
    [
      'Accounts used in Transactions that do not exist yet are created (as money accounts); unknown categories too. Assets must be defined (Assets tab or already in Kaka).',
    ],
    [
      'Duplicates of what is already in Kaka are skipped. The whole import is one batch: Undo voids it all; nothing is deleted from your ledger.',
    ],
    ['Kaka never invents prices: Prices are imported exactly as written.'],
  ];

  static const _transactions = [
    ['date', 'type', 'amount', 'account', 'category', 'to account', 'currency', 'note'],
    [
      '# 2026-10-23 or 1405/08/01',
      'expense | income | transfer (هزینه / درآمد / انتقال)',
      'positive number / مبلغ مثبت',
      'account name / نام حساب',
      'category (not for transfers) / دسته',
      'only for transfer / فقط برای انتقال',
      'IRT, IRR, USD… (optional)',
      'optional / اختیاری',
    ],
    ['2026-10-01', 'income', '25000000', 'Sample Bank', 'Salary (example)', '', 'IRT', 'example row — delete me'],
    ['1405/07/12', 'expense', '350000', 'Sample Bank', 'Groceries (example)', '', 'IRT', 'نمونه — پاک کن'],
    ['2026-10-05', 'transfer', '1000000', 'Sample Bank', '', 'Sample Cash', 'IRT', 'example transfer'],
  ];

  static const _full = <String, List<List<String>>>{
    'Accounts': [
      ['name', 'type', 'currency', 'opening balance'],
      ['# account name', 'asset | liability (دارایی / بدهی)', 'IRT, IRR, USD…', 'balance on the start day (optional)'],
      ['Sample Bank', 'asset', 'IRT', '5000000'],
      ['Sample Cash', 'asset', 'IRT', '200000'],
      ['Sample USD Wallet', 'asset', 'USD', '150'],
    ],
    'Categories': [
      ['name', 'type'],
      ['# category name / نام دسته', 'expense | income (هزینه / درآمد)'],
      ['Groceries (example)', 'expense'],
      ['Salary (example)', 'income'],
    ],
    'Transactions': _transactions,
    'Transfers': [
      ['date', 'from account', 'to account', 'amount', 'currency', 'note'],
      ['# date', 'from / از حساب', 'to / به حساب (same currency)', 'positive number', 'optional', 'optional'],
      ['2026-10-06', 'Sample Bank', 'Sample Cash', '500000', 'IRT', 'example'],
    ],
    'Platforms': [
      ['name', 'kind', 'buy fee %', 'sell fee %'],
      [
        '# broker / exchange name',
        'exchange | broker | wallet | app | bank | home | person | other',
        'e.g. 0.37',
        'e.g. 0.88',
      ],
      ['Sample Broker', 'broker', '0.3712', '0.88'],
      ['Sample Exchange', 'exchange', '0.2', '0.2'],
    ],
    'Assets': [
      ['symbol', 'name (en)', 'name (fa)', 'class', 'unit', 'decimals', 'quote currency'],
      [
        '# short unique code',
        'English name',
        'نام فارسی',
        'metal | coin | crypto | stock | fund | bond | realEstate | vehicle | collectible | other',
        'gram, pcs…',
        'digits after the point for quantity (0–12)',
        'optional',
      ],
      ['SAMPLECOIN', 'Sample coin', 'سکهٔ نمونه', 'coin', 'pcs', '0', 'IRR'],
      ['SAMPLETOKEN', 'Sample token', 'توکن نمونه', 'crypto', '', '8', 'USD'],
    ],
    'People': [
      ['name', 'direction', 'amount', 'currency', 'date', 'note'],
      ['# person', 'they owe me | i owe (طلب دارم / بدهکارم)', 'positive number', 'optional', 'optional', 'optional'],
      ['Sample Friend', 'they owe me', '300000', 'IRT', '2026-10-02', 'example'],
      ['Sample Shop', 'i owe', '120000', 'IRT', '', 'example'],
    ],
    'Trades': [
      ['date', 'kind', 'asset', 'quantity', 'total', 'fee', 'cost', 'platform', 'cash account', 'currency', 'note'],
      [
        '# date',
        'buy | sell | opening | gift in | gift out | income | adjust in | adjust out',
        'symbol or name',
        'decimal quantity',
        'paid (buy, fees included) / received (sell, net) / income amount',
        'informational',
        'opening/gift in/adjust in: cost (empty = unknown)',
        'optional, from Platforms',
        'optional money account (same currency)',
        'optional',
        'optional',
      ],
      ['2026-10-03', 'buy', 'SAMPLECOIN', '2', '1800000', '', '', 'Sample Broker', 'Sample Bank', 'IRT', 'example'],
      [
        '2026-09-01',
        'opening',
        'SAMPLETOKEN',
        '0.01',
        '',
        '',
        '',
        'Sample Exchange',
        '',
        'USD',
        'already owned, cost unknown',
      ],
      ['2026-10-09', 'sell', 'SAMPLECOIN', '1', '950000', '', '', 'Sample Broker', 'Sample Bank', 'IRT', 'example'],
    ],
    'Prices': [
      ['date', 'asset', 'price', 'currency'],
      ['# date', 'symbol or name', 'price of ONE unit (as you know it — never guessed)', 'optional'],
      ['2026-10-10', 'SAMPLECOIN', '960000', 'IRT'],
    ],
    'FX rates': [
      ['date', 'currency', 'rate'],
      ['# date', 'USD, EUR… (not the app currency)', '1 unit = this many in the app currency (toman if you use toman)'],
      ['2026-10-01', 'USD', '105000'],
    ],
  };

  /// One Transactions tab plus README.
  static Map<String, List<List<String>>> simple() => {readmeTab: _readme, 'Transactions': _transactions};

  /// Every tab plus README.
  static Map<String, List<List<String>>> full() => {readmeTab: _readme, ..._full};

  static const simpleFile = 'kaka-import-simple.xlsx';
  static const fullFile = 'kaka-import-full.xlsx';

  /// Header names for docs: tab → accepted English / Persian names per column.
  static Map<ImportSheet, List<ImportColumn>> get schema => ImportSchema.columns;
}
