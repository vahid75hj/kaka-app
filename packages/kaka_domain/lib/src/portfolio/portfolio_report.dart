import '../fx/exchange_rate.dart';
import '../money/currency.dart';
import '../money/money.dart';
import '../report/csv_export.dart';
import 'cost_basis.dart';
import 'event.dart';
import 'instrument.dart';

/// What happened to one asset during a month, in the base currency (each amount at the
/// stored rate nearest on/before its date).
class AssetMonthRow {
  AssetMonthRow(this.instrument);
  final Instrument instrument;
  int bought = 0;
  int sold = 0;
  int income = 0;
  int fees = 0;
  int realized = 0;
  int events = 0;
}

/// Monthly portfolio activity: buys, sales, income, fees and realized gain per asset.
class PortfolioMonthReport {
  PortfolioMonthReport._(this.base, this.rows, this.unconverted, this.todayRateUsed);
  final Currency base;

  /// Some amounts had no rate as old as their date and used the latest rate instead.
  final bool todayRateUsed;
  final List<AssetMonthRow> rows;

  /// Native amounts that had no exchange rate (left out of the totals).
  final List<Money> unconverted;

  int get bought => rows.fold(0, (s, r) => s + r.bought);
  int get sold => rows.fold(0, (s, r) => s + r.sold);
  int get income => rows.fold(0, (s, r) => s + r.income);
  int get fees => rows.fold(0, (s, r) => s + r.fees);
  int get realized => rows.fold(0, (s, r) => s + r.realized);

  /// Events in [from, to). Realized gain = realized up to [to] − realized before [from],
  /// so it follows the same cost method as the holdings.
  static PortfolioMonthReport build(
    List<Instrument> instruments,
    List<PortfolioEvent> events,
    CurrencyConverter fx, {
    required DateTime from,
    required DateTime to,
  }) {
    final live = events.where((e) => !e.isVoided).toList();
    final byId = {for (final i in instruments) i.id: i};
    final rows = <String, AssetMonthRow>{};
    final unconverted = <Money>[];
    var todayRateUsed = false;
    AssetMonthRow row(String id) => rows.putIfAbsent(id, () => AssetMonthRow(byId[id]!));
    int? base(int minor, Currency c, DateTime at) {
      if (minor == 0) return 0;
      final b = fx.toBaseAsOf(Money(minor, c), at);
      if (b == null) {
        unconverted.add(Money(minor, c));
        return null;
      }
      todayRateUsed |= b.fallback;
      return b.money.minor;
    }

    for (final e in live) {
      if (e.at.isBefore(from) || !e.at.isBefore(to) || !byId.containsKey(e.instrumentId)) continue;
      final r = row(e.instrumentId)..events += 1;
      final g = e.gross ?? 0;
      switch (e.kind) {
        case EventKind.buy:
          r.bought += base(g, e.currency, e.at) ?? 0;
        case EventKind.sell:
          r.sold += base(g, e.currency, e.at) ?? 0;
        case EventKind.income:
          r.income += base(e.qty == 0 ? g : (e.cost ?? 0), e.currency, e.at) ?? 0;
        default:
          break;
      }
      if (e.kind == EventKind.buy || e.kind == EventKind.sell) r.fees += base(e.fee, e.currency, e.at) ?? 0;
    }

    Map<String, (int, Currency)> realizedBy(DateTime until) {
      final out = <String, (int, Currency)>{};
      final upTo = live.where((e) => e.at.isBefore(until)).toList();
      for (final h in CostBasis.compute(instruments, upTo).holdings.values) {
        out[h.key] = (h.realized, h.currency);
      }
      return out;
    }

    final before = realizedBy(from);
    final after = realizedBy(to);
    for (final e in after.entries) {
      final delta = e.value.$1 - (before[e.key]?.$1 ?? 0);
      if (delta == 0) continue;
      final id = e.key.split('|').first;
      if (!byId.containsKey(id)) continue;
      // Realized over the month: valued at the month-end rate.
      row(id).realized += base(delta, e.value.$2, to.subtract(const Duration(seconds: 1))) ?? 0;
    }
    final list = rows.values.toList()..sort((a, b) => (b.bought + b.sold).compareTo(a.bought + a.sold));
    return PortfolioMonthReport._(fx.base, list, unconverted, todayRateUsed);
  }
}

/// RFC 4180 CSV of portfolio events (voided ones included and marked), exact decimals.
abstract final class PortfolioEventCsv {
  static const header = [
    'date',
    'kind',
    'asset',
    'symbol',
    'platform',
    'quantity',
    'total',
    'fee',
    'cost',
    'currency',
    'note',
    'voided',
    'id',
  ];

  static String build(
    Iterable<PortfolioEvent> events,
    Map<String, Instrument> instruments,
    Map<String, String> platformNames, {
    bool persian = false,
  }) {
    final rows = <List<String>>[header];
    for (final e in events) {
      final i = instruments[e.instrumentId];
      final scale = e.currency.storageScale;
      String m(int? v) => v == null ? '' : TransactionCsv.decimal(v, scale);
      rows.add([
        e.at.toIso8601String(),
        e.kind.name,
        i == null ? e.instrumentId : (persian && i.nameFa.isNotEmpty ? i.nameFa : i.nameEn),
        i?.symbol ?? '',
        platformNames[e.platformId] ?? '',
        i == null ? '${e.qty}' : Qty.format(e.qty, i.qtyScale),
        m(e.gross),
        e.fee == 0 ? '' : m(e.fee),
        m(e.cost),
        e.currency.code,
        e.note,
        e.isVoided ? 'yes' : '',
        e.id,
      ]);
    }
    return '\ufeff${rows.map((r) => r.map(TransactionCsv.cell).join(',')).join('\r\n')}\r\n';
  }
}
