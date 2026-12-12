import '../failures.dart';
import '../format/digits.dart';
import '../fx/exchange_rate.dart';
import '../fx/rational.dart';
import '../ledger/account.dart';
import '../ledger/ledger_transaction.dart';
import '../money/amount_parser.dart';
import '../money/currency.dart';
import '../money/display_unit.dart';
import '../money/money.dart';
import '../portfolio/event.dart';
import '../portfolio/instrument.dart';
import 'csv_import.dart';
import 'import_schema.dart';

/// A problem with one row: tab, 1-based row number, and a stable code (`bad_date`, `unknown_asset`…).
class ImportIssue {
  const ImportIssue(this.sheet, this.row, this.code, [this.detail]);
  final ImportSheet sheet;
  final int row;
  final String code;
  final String? detail;

  @override
  String toString() => '${sheet.name}:$row $code${detail == null ? '' : ' ($detail)'}';
}

/// One validated row, ready to apply.
class ImportRecord {
  ImportRecord(this.sheet, this.row, this.values);
  final ImportSheet sheet;
  final int row;
  final Map<String, Object?> values;

  /// Already in Kaka (or earlier in the file); skipped.
  bool duplicate = false;
}

/// Everything read from a workbook: valid records per tab, issues and duplicates.
class ImportPlan {
  ImportPlan(this.records, this.issues);
  final Map<ImportSheet, List<ImportRecord>> records;
  final List<ImportIssue> issues;

  int count(ImportSheet s) => records[s]?.where((r) => !r.duplicate).length ?? 0;
  int duplicates(ImportSheet s) => records[s]?.where((r) => r.duplicate).length ?? 0;
  int get total => ImportSheet.values.fold(0, (n, s) => n + count(s));
}

/// What the app already has, for references and duplicate checks.
class ImportContext {
  ImportContext({
    required this.accounts,
    required this.instruments,
    required this.platforms,
    required this.events,
    required this.transactions,
    required this.prices,
    required this.rates,
    required this.base,
    required this.defaultUnit,
    required this.jalali,
  });
  final List<Account> accounts;
  final List<Instrument> instruments;
  final List<AssetPlatform> platforms;
  final List<PortfolioEvent> events;
  final List<LedgerTransaction> transactions;
  final List<PriceQuote> prices;
  final List<ExchangeRate> rates;
  final Currency base;

  /// Unit for amounts without a currency (toman when the app shows toman).
  final DisplayUnit defaultUnit;
  final JalaliToGregorian jalali;
}

String importKey(String s) => ImportSchema.norm(s);

bool instrumentMatches(Instrument i, String key) =>
    !i.archived &&
    ((i.symbol.isNotEmpty && importKey(i.symbol) == key) ||
        importKey(i.id) == key ||
        (i.nameEn.isNotEmpty && importKey(i.nameEn) == key) ||
        (i.nameFa.isNotEmpty && importKey(i.nameFa) == key));

/// Reads Kaka import workbooks: Simple = one Transactions tab; Full = any subset of the tabs.
abstract final class WorkbookImport {
  static const _expense = {'expense', 'هزینه', 'خرج'};
  static const _income = {'income', 'درآمد'};
  static const _transfer = {'transfer', 'انتقال'};
  static const _liability = {'liability', 'loan', 'credit card', 'بدهی', 'وام', 'کارت اعتباری'};
  static const _theyOwe = {'they owe me', 'they owe', 'receivable', 'طلب', 'طلب دارم'};
  static const _iOwe = {'i owe', 'payable', 'بدهی', 'بدهکارم'};
  static const tradeKinds = {
    'buy': EventKind.buy,
    'خرید': EventKind.buy,
    'sell': EventKind.sell,
    'فروش': EventKind.sell,
    'opening': EventKind.opening,
    'موجودی اولیه': EventKind.opening,
    'gift in': EventKind.giftIn,
    'هدیه گرفتم': EventKind.giftIn,
    'gift out': EventKind.giftOut,
    'هدیه دادم': EventKind.giftOut,
    'income': EventKind.income,
    'dividend': EventKind.income,
    'سود': EventKind.income,
    'adjust in': EventKind.adjustIn,
    'اصلاح افزایش': EventKind.adjustIn,
    'adjust out': EventKind.adjustOut,
    'اصلاح کاهش': EventKind.adjustOut,
  };

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Validates every tab against [ctx] plus what earlier tabs define (accounts,
  /// assets and platforms can be referenced by name / symbol).
  static ImportPlan parse(Map<ImportSheet, List<List<String>>> sheets, ImportContext ctx) {
    final records = <ImportSheet, List<ImportRecord>>{};
    final issues = <ImportIssue>[];
    final accounts = <String, Currency>{
      for (final a in ctx.accounts)
        if (a.type.isBalanceSheet && !a.isSystem && !a.archived) importKey(a.name): a.currency,
    };
    final accountIds = {
      for (final a in ctx.accounts)
        if (a.type.isBalanceSheet && !a.isSystem && !a.archived) importKey(a.name): a.id,
    };
    final categories = {
      for (final a in ctx.accounts)
        if (a.type == AccountType.expense || a.type == AccountType.income) '${a.type.name}|${importKey(a.name)}',
    };
    final assets = <String, int>{};
    for (final i in ctx.instruments.where((i) => !i.archived)) {
      for (final n in [i.symbol, i.id, i.nameEn, i.nameFa]) {
        if (n.isNotEmpty) assets[importKey(n)] = i.qtyScale;
      }
    }
    final platforms = {for (final p in ctx.platforms) importKey(p.name)};
    final people = {
      for (final a in ctx.accounts)
        if (a.role != AccountRole.normal) importKey(a.name),
    };
    final txnKeys = <String, int>{};
    for (final t in ctx.transactions.where((t) => !t.isVoided)) {
      for (final p in t.postings) {
        final k = '${p.accountId}|${_day(t.occurredAt)}|${p.amount.minor}';
        txnKeys[k] = (txnKeys[k] ?? 0) + 1;
      }
    }
    final priceIds = {for (final p in ctx.prices) p.id};
    final rateKeys = {for (final r in ctx.rates) '${r.currency.code}|${_day(r.date)}'};
    final eventKeys = <String, int>{};
    for (final e in ctx.events.where((e) => !e.isVoided)) {
      final k = '${e.instrumentId}|${e.kind.name}|${_day(e.at)}|${e.qty}|${e.gross}';
      eventKeys[k] = (eventKeys[k] ?? 0) + 1;
    }
    String? instrumentIdOf(String key) => ctx.instruments.where((i) => instrumentMatches(i, key)).firstOrNull?.id;
    bool take(Map<String, int> m, String k) {
      final c = m[k] ?? 0;
      if (c == 0) return false;
      m[k] = c - 1;
      return true;
    }

    for (final sheet in ImportSheet.values) {
      final table = sheets[sheet];
      if (table == null) continue;
      final list = records[sheet] = [];
      final headerAt = table.indexWhere((r) => r.any((c) => c.trim().isNotEmpty));
      if (headerAt < 0) continue;
      final cols = ImportSchema.mapHeader(sheet, table[headerAt]);
      final missing = ImportSchema.columns[sheet]!.where((c) => c.required && !cols.containsKey(c.id));
      if (missing.isNotEmpty) {
        issues.add(ImportIssue(sheet, headerAt + 1, 'missing_column', missing.map((c) => c.names.first).join(', ')));
        continue;
      }
      for (var n = headerAt + 1; n < table.length; n++) {
        final r = table[n];
        // Blank rows and hint rows (first cell starting with #) are skipped.
        if (r.every((c) => c.trim().isEmpty) || (r.isNotEmpty && r.first.trim().startsWith('#'))) continue;
        String cell(String id) {
          final i = cols[id];
          return i == null || i >= r.length ? '' : r[i].trim();
        }

        try {
          final v = _row(sheet, cell, ctx);
          final rec = ImportRecord(sheet, n + 1, v);
          switch (sheet) {
            case ImportSheet.rates:
              rec.duplicate = !rateKeys.add('${(v['currency']! as Currency).code}|${_day(v['date']! as DateTime)}');
            case ImportSheet.accounts:
              final k = importKey(v['name']! as String);
              rec.duplicate = accounts.containsKey(k);
              accounts.putIfAbsent(k, () => v['currency']! as Currency);
            case ImportSheet.categories:
              rec.duplicate = !categories.add('${(v['type']! as AccountType).name}|${importKey(v['name']! as String)}');
            case ImportSheet.platforms:
              rec.duplicate = !platforms.add(importKey(v['name']! as String));
            case ImportSheet.assets:
              final k = importKey(v['symbol']! as String);
              rec.duplicate = assets.containsKey(k);
              assets.putIfAbsent(k, () => v['decimals']! as int);
              final en = importKey(v['name_en']! as String);
              final fa = importKey(v['name_fa']! as String);
              if (!rec.duplicate) {
                if (en.isNotEmpty) assets.putIfAbsent(en, () => v['decimals']! as int);
                if (fa.isNotEmpty) assets.putIfAbsent(fa, () => v['decimals']! as int);
              }
            case ImportSheet.people:
              rec.duplicate = !people.add(importKey(v['name']! as String));
            case ImportSheet.transactions || ImportSheet.transfers:
              final m = v['amount']! as Money;
              final from = importKey(v['account']! as String);
              if ((accounts[from] ?? m.currency) != m.currency) throw const FormatException('currency_mismatch');
              final to = v['to_account'] as String?;
              if (to != null) {
                final tk = importKey(to);
                if (tk == from) throw const FormatException('same_account');
                if ((accounts[tk] ?? m.currency) != m.currency) throw const FormatException('currency_mismatch');
                accounts.putIfAbsent(tk, () => m.currency);
              }
              accounts.putIfAbsent(from, () => m.currency);
              final id = accountIds[from];
              if (id != null) {
                final signed = v['kind'] == 'income' ? m.minor : -m.minor;
                rec.duplicate = take(txnKeys, '$id|${_day(v['date']! as DateTime)}|$signed');
              }
            case ImportSheet.trades:
              final a = importKey(v['asset']! as String);
              final scale = assets[a] ?? (throw const FormatException('unknown_asset'));
              final raw = v['quantity_text']! as String;
              final kind = v['kind']! as EventKind;
              final qty = raw.isEmpty ? 0 : Qty.parse(raw, scale);
              if (kind != EventKind.income && qty <= 0) throw const FormatException('bad_quantity');
              v['qty'] = qty;
              final p = v['platform'] as String?;
              if (p != null && !platforms.contains(importKey(p))) throw const FormatException('unknown_platform');
              final cash = v['cash_account'] as String?;
              if (cash != null) {
                final cc = accounts[importKey(cash)] ?? (throw const FormatException('unknown_account'));
                if (cc != v['currency']) throw const FormatException('currency_mismatch');
              }
              final iid = instrumentIdOf(a);
              if (iid != null) {
                rec.duplicate = take(eventKeys, '$iid|${kind.name}|${_day(v['date']! as DateTime)}|$qty|${v['total']}');
              }
            case ImportSheet.prices:
              final a = importKey(v['asset']! as String);
              if (!assets.containsKey(a)) throw const FormatException('unknown_asset');
              final iid = instrumentIdOf(a);
              final m = v['price']! as Money;
              final d = v['date']! as DateTime;
              final day = DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10);
              rec.duplicate = iid != null && priceIds.contains('$iid|${m.currency.code}|$day|import');
          }
          list.add(rec);
        } on FormatException catch (e) {
          issues.add(ImportIssue(sheet, n + 1, e.message));
        } on DomainException catch (e) {
          issues.add(ImportIssue(sheet, n + 1, e.code));
        } on ArgumentError {
          issues.add(ImportIssue(sheet, n + 1, 'bad_value'));
        }
      }
    }
    return ImportPlan(records, issues);
  }

  static ({Currency currency, DisplayUnit unit}) _unit(String code, ImportContext ctx) {
    final c = Digits.normalize(code).trim().toUpperCase();
    if (c.isEmpty) return (currency: ctx.defaultUnit.currency, unit: ctx.defaultUnit);
    if (const {'IRT', 'TMN', 'TOMAN', 'تومان'}.contains(c)) return (currency: Currency.irr, unit: DisplayUnit.irt);
    if (c == 'ریال') return (currency: Currency.irr, unit: DisplayUnit.of(Currency.irr));
    try {
      final cur = Currency.byCode(c);
      return (currency: cur, unit: DisplayUnit.of(cur));
    } on ArgumentError {
      throw const FormatException('bad_currency');
    }
  }

  static Money _money(String raw, DisplayUnit unit, {bool allowZero = false}) {
    final s = Digits.normalize(raw).replaceAll(RegExp(r'[\s\u200e\u200f]'), '');
    final Money m;
    try {
      m = AmountParser.parse(s, unit);
    } on Object {
      throw const FormatException('bad_amount');
    }
    if (m.minor < 0 || (!allowZero && m.minor == 0)) throw const FormatException('bad_amount');
    return m;
  }

  static DateTime _date(String raw, ImportContext ctx) =>
      CsvImport.parseDate(raw, jalali: ctx.jalali) ?? (throw const FormatException('bad_date'));

  static String? _opt(String s) => s.isEmpty ? null : s;

  static String _required(String s, String code) => s.isEmpty ? throw FormatException(code) : s;

  static Map<String, Object?> _row(ImportSheet sheet, String Function(String) cell, ImportContext ctx) {
    String k(String id) => importKey(cell(id));
    switch (sheet) {
      case ImportSheet.accounts:
        final u = _unit(cell('currency'), ctx);
        final ob = cell('opening_balance');
        return {
          'name': _required(cell('name'), 'name_required'),
          'type': _liability.contains(k('type')) ? AccountType.liability : AccountType.asset,
          'currency': u.currency,
          'opening': ob.isEmpty ? null : _money(ob, u.unit, allowZero: true),
        };
      case ImportSheet.categories:
        final t = k('type');
        return {
          'name': _required(cell('name'), 'name_required'),
          'type': _expense.contains(t)
              ? AccountType.expense
              : (_income.contains(t) ? AccountType.income : throw const FormatException('bad_type')),
        };
      case ImportSheet.transactions || ImportSheet.transfers:
        final u = _unit(cell('currency'), ctx);
        final t = sheet == ImportSheet.transfers ? 'transfer' : k('type');
        final kind = _expense.contains(t)
            ? 'expense'
            : _income.contains(t)
            ? 'income'
            : _transfer.contains(t)
            ? 'transfer'
            : throw const FormatException('bad_type');
        final account = _required(
          sheet == ImportSheet.transfers ? cell('from_account') : cell('account'),
          'account_required',
        );
        final to = _opt(cell('to_account'));
        if (kind == 'transfer' && to == null) throw const FormatException('to_account_required');
        return {
          'date': _date(cell('date'), ctx),
          'kind': kind,
          'amount': _money(cell('amount'), u.unit),
          'account': account,
          'to_account': kind == 'transfer' ? to : null,
          'category': kind == 'transfer' ? null : _opt(cell('category')),
          'note': cell('note'),
        };
      case ImportSheet.platforms:
        return {
          'name': _required(cell('name'), 'name_required'),
          'kind': PlatformKind.values.where((p) => p.name == k('kind')).firstOrNull ?? PlatformKind.other,
          'buy_fee': FeeProfile.parsePercent(cell('buy_fee').replaceAll('%', '').replaceAll('٪', '')),
          'sell_fee': FeeProfile.parsePercent(cell('sell_fee').replaceAll('%', '').replaceAll('٪', '')),
        };
      case ImportSheet.assets:
        final sym = _required(cell('symbol'), 'symbol_required').toUpperCase();
        final d = cell('decimals');
        final q = cell('quote_currency');
        final decimals = d.isEmpty ? 0 : int.tryParse(Digits.normalize(d)) ?? -1;
        if (decimals < 0 || decimals > 12) throw const FormatException('bad_decimals');
        return {
          'symbol': sym,
          'name_en': cell('name_en').isEmpty ? sym : cell('name_en'),
          'name_fa': cell('name_fa'),
          'class': AssetClass.values.where((a) => a.name.toLowerCase() == k('class')).firstOrNull ?? AssetClass.other,
          'unit': cell('unit'),
          'decimals': decimals,
          'quote': q.isEmpty ? null : _unit(q, ctx).currency,
        };
      case ImportSheet.trades:
        final kind = tradeKinds[k('kind')] ?? (throw const FormatException('bad_kind'));
        final u = _unit(cell('currency'), ctx);
        final total = cell('total');
        final fee = cell('fee');
        final cost = cell('cost');
        if ((kind == EventKind.buy || kind == EventKind.sell || kind == EventKind.income) && total.isEmpty) {
          throw const FormatException('total_required');
        }
        return {
          'date': _date(cell('date'), ctx),
          'kind': kind,
          'asset': cell('asset'),
          'quantity_text': Digits.normalize(cell('quantity')),
          'total': total.isEmpty ? null : _money(total, u.unit).minor,
          'fee': fee.isEmpty ? 0 : _money(fee, u.unit, allowZero: true).minor,
          'cost': cost.isEmpty ? null : _money(cost, u.unit, allowZero: true).minor,
          'platform': _opt(cell('platform')),
          'cash_account': _opt(cell('cash_account')),
          'currency': u.currency,
          'note': cell('note'),
        };
      case ImportSheet.prices:
        final u = _unit(cell('currency'), ctx);
        return {
          'date': _date(cell('date'), ctx),
          'asset': _required(cell('asset'), 'unknown_asset'),
          'price': _money(cell('price'), u.unit),
        };
      case ImportSheet.rates:
        final u = _unit(cell('currency'), ctx);
        if (u.currency == ctx.base) throw const FormatException('rate_of_base');
        final raw = Digits.normalize(cell('rate')).replaceAll(RegExp(r'[,٬\s]'), '').replaceAll('٫', '.');
        Decimal rate;
        try {
          rate = Decimal.parse(raw);
        } on Object {
          throw const FormatException('bad_rate');
        }
        if (rate.numerator <= BigInt.zero) throw const FormatException('bad_rate');
        // Rates are "1 unit = N base major units"; when amounts are shown in toman the
        // sheet gives toman, so ×10 to rial (the stored base).
        if (ctx.base == Currency.irr && ctx.defaultUnit == DisplayUnit.irt) rate = rate.scaled(1);
        return {'date': _date(cell('date'), ctx), 'currency': u.currency, 'rate': rate};
      case ImportSheet.people:
        final u = _unit(cell('currency'), ctx);
        final d = k('direction');
        return {
          'name': _required(cell('name'), 'name_required'),
          'role': _theyOwe.contains(d)
              ? AccountRole.receivable
              : (_iOwe.contains(d) ? AccountRole.payable : throw const FormatException('bad_direction')),
          'amount': _money(cell('amount'), u.unit),
          'note': cell('note'),
        };
    }
  }
}
