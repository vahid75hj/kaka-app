import 'package:meta/meta.dart';

import '../format/digits.dart';
import '../money/amount_parser.dart';
import '../money/currency.dart';
import '../money/display_unit.dart';
import '../portfolio/event.dart';
import '../portfolio/instrument.dart';
import '../portfolio/cost_basis.dart' show roundHalfEven;
import 'csv_import.dart';

/// Columns of a trade (buy / sell) CSV, e.g. a broker or exchange export.
enum TradeField { date, side, asset, quantity, total, price, fee, currency, note, voided }

class TradeMapping {
  const TradeMapping(this.columns);
  final Map<TradeField, int> columns;

  /// Needs a date, buy/sell, asset, quantity, and a total or unit price.
  bool get isValid =>
      columns.containsKey(TradeField.date) &&
      columns.containsKey(TradeField.side) &&
      columns.containsKey(TradeField.asset) &&
      columns.containsKey(TradeField.quantity) &&
      (columns.containsKey(TradeField.total) || columns.containsKey(TradeField.price));

  TradeMapping withField(TradeField f, int? column) => TradeMapping(
    {...columns}
      ..removeWhere((k, _) => k == f)
      ..addAll({f: ?column}),
  );

  static const _synonyms = {
    TradeField.date: ['date', 'تاریخ', 'time', 'زمان', 'datetime', 'date(utc)'],
    TradeField.side: ['side', 'kind', 'type', 'نوع', 'نوع معامله', 'buy/sell', 'خرید/فروش'],
    TradeField.asset: ['symbol', 'asset', 'نماد', 'دارایی', 'coin', 'ticker', 'instrument', 'pair', 'market'],
    TradeField.quantity: ['quantity', 'qty', 'amount', 'مقدار', 'تعداد', 'volume', 'executed'],
    TradeField.total: ['total', 'مبلغ کل', 'مبلغ', 'value', 'ارزش', 'cost', 'proceeds'],
    TradeField.price: ['price', 'قیمت', 'unit price', 'قیمت واحد', 'rate'],
    TradeField.fee: ['fee', 'کارمزد', 'commission', 'fees'],
    TradeField.currency: ['currency', 'ارز', 'quote'],
    TradeField.note: ['note', 'توضیحات', 'description', 'memo', 'شرح'],
    TradeField.voided: ['voided'],
  };

  /// Guesses columns from header names (English or Persian), exact matches first.
  static TradeMapping detect(List<String> header) {
    final norm = [for (final h in header) h.trim().toLowerCase().replaceAll('\u200c', ' ')];
    final out = <TradeField, int>{};
    for (final exact in [true, false]) {
      for (final f in TradeField.values) {
        if (out.containsKey(f)) continue;
        for (var i = 0; i < norm.length; i++) {
          if (out.containsValue(i) || norm[i].isEmpty) continue;
          final hit = _synonyms[f]!.any((s) => exact ? norm[i] == s : s.length > 2 && norm[i].contains(s));
          if (hit) {
            out[f] = i;
            break;
          }
        }
      }
    }
    return TradeMapping(out);
  }
}

/// One parsed trade line.
@immutable
class TradeRow {
  const TradeRow({
    required this.line,
    required this.date,
    required this.side,
    required this.instrument,
    required this.qty,
    required this.total,
    required this.currency,
    this.fee = 0,
    this.note = '',
    this.duplicate = false,
  });
  final int line;
  final DateTime date;

  /// [EventKind.buy] or [EventKind.sell].
  final EventKind side;
  final Instrument instrument;
  final int qty;

  /// Paid (buy, fees included) or received (sell, net of fees), minor units of [currency].
  final int total;
  final int fee;
  final Currency currency;
  final String note;

  /// Matches an existing live event (same asset, side, day, quantity and total).
  final bool duplicate;

  TradeRow asDuplicate() => TradeRow(
    line: line,
    date: date,
    side: side,
    instrument: instrument,
    qty: qty,
    total: total,
    currency: currency,
    fee: fee,
    note: note,
    duplicate: true,
  );
}

/// Why a line could not be read.
enum TradeLineError { date, side, asset, quantity, amount, currency }

class TradeReadResult {
  const TradeReadResult(this.rows, this.errors, {this.skipped = 0});
  final List<TradeRow> rows;

  /// 1-based line → reason.
  final Map<int, TradeLineError> errors;

  /// Lines that are not trades (other event kinds in a Kaka export, voided rows).
  final int skipped;
}

abstract final class TradeImport {
  static const _buy = {'buy', 'b', 'خرید', 'bought', 'long'};
  static const _sell = {'sell', 's', 'فروش', 'sold', 'short'};

  /// Reads trades after the header. Assets match an existing instrument by symbol, name
  /// (fa/en) or id; a pair like `BTC/USDT` or `BTCUSDT` matches its base symbol. Money is
  /// read in [unitFor] (e.g. toman for rial); the currency column (ISO code) wins over
  /// [defaultCurrency].
  static TradeReadResult read(
    List<List<String>> table,
    TradeMapping mapping,
    List<Instrument> instruments, {
    required Currency defaultCurrency,
    required DisplayUnit Function(Currency) unitFor,
    required JalaliToGregorian jalali,
    bool hasHeader = true,
  }) {
    final rows = <TradeRow>[];
    final errors = <int, TradeLineError>{};
    var skipped = 0;
    String cell(List<String> r, TradeField f) {
      final i = mapping.columns[f];
      return i == null || i >= r.length ? '' : r[i].trim();
    }

    for (var n = hasHeader ? 1 : 0; n < table.length; n++) {
      final r = table[n];
      if (r.every((c) => c.trim().isEmpty)) continue;
      if (cell(r, TradeField.voided) == 'yes') {
        skipped++;
        continue;
      }
      final line = n + 1;
      final sideText = Digits.normalize(cell(r, TradeField.side)).toLowerCase();
      final side = _buy.contains(sideText) ? EventKind.buy : (_sell.contains(sideText) ? EventKind.sell : null);
      if (side == null) {
        // A Kaka export also lists gifts, splits, transfers…: not trades.
        if (EventKind.values.any((k) => k.name.toLowerCase() == sideText)) {
          skipped++;
        } else {
          errors[line] = TradeLineError.side;
        }
        continue;
      }
      final date = CsvImport.parseDate(cell(r, TradeField.date), jalali: jalali);
      if (date == null) {
        errors[line] = TradeLineError.date;
        continue;
      }
      final instrument = matchInstrument(cell(r, TradeField.asset), instruments);
      if (instrument == null) {
        errors[line] = TradeLineError.asset;
        continue;
      }
      int qty;
      try {
        qty = Qty.parse(cell(r, TradeField.quantity).replaceAll('-', ''), instrument.qtyScale);
      } on FormatException {
        errors[line] = TradeLineError.quantity;
        continue;
      }
      if (qty <= 0) {
        errors[line] = TradeLineError.quantity;
        continue;
      }
      final code = cell(r, TradeField.currency).toUpperCase();
      final toman = const {'IRT', 'TMN', 'TOMAN', 'تومان'}.contains(code);
      Currency currency;
      try {
        currency = toman ? Currency.irr : (code.isEmpty ? defaultCurrency : Currency.byCode(code));
      } on Object {
        errors[line] = TradeLineError.currency;
        continue;
      }
      final unit = toman ? DisplayUnit.irt : unitFor(currency);
      int? money(String raw) {
        final s = Digits.normalize(raw).replaceAll(RegExp(r'[\s\u200e\u200f−-]'), '');
        if (s.isEmpty) return null;
        try {
          return AmountParser.parse(s, unit).minor;
        } on Object {
          return -1;
        }
      }

      var total = money(cell(r, TradeField.total));
      if (total == null) {
        final price = money(cell(r, TradeField.price));
        if (price != null && price > 0) {
          total = roundHalfEven(
            BigInt.from(price) * BigInt.from(qty),
            BigInt.from(10).pow(instrument.qtyScale),
          ).toInt();
        }
      }
      final fee = money(cell(r, TradeField.fee)) ?? 0;
      if (total == null || total <= 0 || fee < 0) {
        errors[line] = TradeLineError.amount;
        continue;
      }
      rows.add(
        TradeRow(
          line: line,
          date: date,
          side: side,
          instrument: instrument,
          qty: qty,
          total: total,
          currency: currency,
          fee: fee,
          note: cell(r, TradeField.note),
        ),
      );
    }
    return TradeReadResult(rows, errors, skipped: skipped);
  }

  /// Exact symbol / id, then pair base (`BTC/USDT`, `BTC-USD`, `BTCUSDT`), then name.
  static Instrument? matchInstrument(String raw, List<Instrument> instruments) {
    final want = Digits.normalize(raw).trim();
    if (want.isEmpty) return null;
    final live = instruments.where((i) => !i.archived).toList();
    final w = want.toLowerCase();
    Instrument? bySymbol(String s) =>
        live.where((i) => i.symbol.isNotEmpty && i.symbol.toLowerCase() == s).firstOrNull ??
        live.where((i) => i.id == s).firstOrNull;
    final exact = bySymbol(w);
    if (exact != null) return exact;
    final base = w.split(RegExp(r'[/\-_: ]')).first;
    final pair = base == w ? null : bySymbol(base);
    if (pair != null) return pair;
    for (final quote in const ['usdt', 'usdc', 'usd', 'irt', 'irr', 'eur', 'btc', 'tmn']) {
      if (w.length > quote.length && w.endsWith(quote)) {
        final hit = bySymbol(w.substring(0, w.length - quote.length));
        if (hit != null) return hit;
      }
    }
    return live.where((i) => i.nameEn.toLowerCase() == w || i.nameFa == want).firstOrNull;
  }

  /// Marks rows already present as live events (same asset, side, calendar day,
  /// quantity, total and currency), counted so two identical trades stay two.
  static List<TradeRow> markDuplicates(List<TradeRow> rows, Iterable<PortfolioEvent> existing) {
    String key(String inst, EventKind k, DateTime d, int qty, int? total, Currency c) =>
        '$inst|${k.name}|${d.year}-${d.month}-${d.day}|$qty|$total|${c.code}';
    final have = <String, int>{};
    for (final e in existing) {
      if (e.isVoided || (e.kind != EventKind.buy && e.kind != EventKind.sell)) continue;
      final k = key(e.instrumentId, e.kind, e.at.toLocal(), e.qty, e.gross, e.currency);
      have[k] = (have[k] ?? 0) + 1;
    }
    return [
      for (final r in rows)
        () {
          final k = key(r.instrument.id, r.side, r.date, r.qty, r.total, r.currency);
          final n = have[k] ?? 0;
          if (n == 0) return r;
          have[k] = n - 1;
          return r.asDuplicate();
        }(),
    ];
  }
}
