import 'dart:math' as math;

import '../fx/exchange_rate.dart';
import '../money/money.dart';
import 'event.dart';
import 'valuation.dart';

/// Money in (negative: you paid) or out (positive: you received) on a date.
class CashFlow {
  const CashFlow(this.at, this.amount);
  final DateTime at;

  /// Minor units, sign from the investor's side.
  final int amount;

  @override
  String toString() => 'CashFlow($at, $amount)';
}

/// Annualized money-weighted return (XIRR).
abstract final class Xirr {
  /// Annual rate r with Σ amount / (1+r)^(days/365) = 0, or null when it cannot be
  /// determined (fewer than two flows, all of one sign, no root, or under ~1 day).
  static double? solve(List<CashFlow> flows) {
    if (flows.length < 2) return null;
    if (!flows.any((f) => f.amount > 0) || !flows.any((f) => f.amount < 0)) return null;
    // Wall-clock dates, so daylight-saving shifts don't bend the day count.
    DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day, d.hour, d.minute);
    final t0 = flows.map((f) => utc(f.at)).reduce((a, b) => a.isBefore(b) ? a : b);
    final years = [for (final f in flows) utc(f.at).difference(t0).inMinutes / 1440 / 365];
    if (years.reduce(math.max) < 1 / 365) return null;
    final amounts = [for (final f in flows) f.amount.toDouble()];
    double npv(double r) {
      var s = 0.0;
      for (var k = 0; k < amounts.length; k++) {
        s += amounts[k] / math.pow(1 + r, years[k]);
      }
      return s;
    }

    // Bracket a sign change on a log grid, then bisect: robust for any flow pattern.
    const lowest = -0.999999;
    final grid = <double>[lowest, -0.99, -0.9, -0.5, -0.2, 0, 0.1, 0.3, 1, 3, 10, 100, 1000, 1e5, 1e7];
    double? lo, hi;
    for (var k = 0; k + 1 < grid.length; k++) {
      final a = npv(grid[k]), b = npv(grid[k + 1]);
      if (a.isNaN || b.isNaN) continue;
      if (a == 0) return grid[k];
      if (a.sign != b.sign) {
        lo = grid[k];
        hi = grid[k + 1];
        break;
      }
    }
    if (lo == null || hi == null) return null;
    var flo = npv(lo);
    for (var k = 0; k < 200; k++) {
      final mid = (lo! + hi!) / 2;
      final fm = npv(mid);
      if (fm == 0 || (hi - lo).abs() < 1e-12) return mid;
      if (fm.sign == flo.sign) {
        lo = mid;
        flo = fm;
      } else {
        hi = mid;
      }
    }
    return (lo! + hi!) / 2;
  }

  /// Flows of one holding (its events, in the holding currency) ending with its value at [now].
  /// Null when a flow is unknown: a quantity of unknown cost came in, something was given
  /// away (its value is not recorded), or there is no current value for a remaining quantity.
  static List<CashFlow>? holdingFlows(Iterable<PortfolioEvent> events, HoldingView view, DateTime now) {
    final flows = <CashFlow>[];
    for (final e in events) {
      if (e.isVoided) continue;
      final f = _flow(e, transfers: true);
      if (f == _unknown) return null;
      if (f != null) flows.add(CashFlow(e.at, f));
    }
    if (view.state.qty > 0) {
      final v = view.marketValue;
      if (v == null || v.currency != view.state.currency) return null;
      flows.add(CashFlow(now, v.minor));
    }
    return flows;
  }

  /// Whole-portfolio flows in [fx]'s base currency: each flow at the stored rate nearest
  /// on/before its date (`todayRateUsed` when some had to use the latest rate instead);
  /// today's value at the latest rate. Transfers between platforms cancel out and are skipped. Holdings whose flows are unknown or cannot be
  /// converted are left out and returned in `skipped` (instrument ids).
  static ({List<CashFlow> flows, Set<String> skipped, bool todayRateUsed}) portfolioFlows(
    Iterable<PortfolioEvent> events,
    Iterable<HoldingView> views,
    CurrencyConverter fx,
    DateTime now,
  ) {
    final viewByInstrumentCur = <String, List<HoldingView>>{};
    for (final v in views) {
      viewByInstrumentCur.putIfAbsent('${v.instrument.id}|${v.state.currency.code}', () => []).add(v);
    }
    // Group platform holdings of the same instrument + currency so transfers cancel.
    final groups = <String, List<PortfolioEvent>>{};
    for (final e in events.where((e) => !e.isVoided)) {
      groups.putIfAbsent('${e.instrumentId}|${e.currency.code}', () => []).add(e);
    }
    final flows = <CashFlow>[];
    final skipped = <String>{};
    var todayRateUsed = false;
    for (final g in groups.entries) {
      final local = <CashFlow>[];
      var ok = true;
      for (final e in g.value) {
        final f = _flow(e, transfers: false);
        if (f == _unknown) {
          ok = false;
          break;
        }
        if (f != null) local.add(CashFlow(e.at, f));
      }
      for (final v in viewByInstrumentCur[g.key] ?? const <HoldingView>[]) {
        if (!ok || v.state.qty <= 0) continue;
        final mv = v.marketValue;
        if (mv == null) {
          ok = false;
        } else {
          local.add(CashFlow(now, mv.minor));
        }
      }
      final currency = g.value.first.currency;
      final converted = <CashFlow>[];
      var fellBack = false;
      for (final c in ok ? local : const <CashFlow>[]) {
        final m = Money(c.amount, currency);
        final b = identical(c.at, now) ? (money: fx.toBase(m), fallback: false) : fx.toBaseAsOf(m, c.at);
        if (b == null || b.money == null) {
          ok = false;
          break;
        }
        fellBack |= b.fallback;
        converted.add(CashFlow(c.at, b.money!.minor));
      }
      if (ok) {
        todayRateUsed |= fellBack;
        flows.addAll(converted);
      } else {
        skipped.add(g.value.first.instrumentId);
      }
    }
    flows.sort((a, b) => a.at.compareTo(b.at));
    return (flows: flows, skipped: skipped, todayRateUsed: todayRateUsed);
  }

  static const _unknown = -0x7fffffffffff;

  /// Investor-side cash of one event; null = none; [_unknown] = value not recorded.
  static int? _flow(PortfolioEvent e, {required bool transfers}) {
    switch (e.kind) {
      case EventKind.buy:
        return -(e.gross ?? 0);
      case EventKind.sell:
        return e.gross ?? 0;
      case EventKind.income:
        return e.qty == 0 ? (e.gross ?? 0) : null; // in-kind income shows up in the final value
      case EventKind.opening || EventKind.giftIn || EventKind.adjustIn:
        final c = e.costMode == CostMode.paid ? e.gross : e.cost;
        return c == null || e.costMode == CostMode.unknown ? _unknown : -c;
      case EventKind.transferIn:
        if (!transfers) return null;
        return e.cost == null ? _unknown : -e.cost!;
      case EventKind.transferOut:
        if (!transfers) return null;
        return e.cost == null ? _unknown : e.cost!;
      case EventKind.giftOut || EventKind.adjustOut:
        return _unknown;
      case EventKind.split:
        return null;
    }
  }
}
