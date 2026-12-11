import 'package:meta/meta.dart';

import '../format/digits.dart';
import '../fx/exchange_rate.dart';
import '../money/currency.dart';
import '../money/money.dart';
import 'event.dart';
import 'instrument.dart';
import 'valuation.dart';

/// A composite ("derived") unit price: `expr` evaluated exactly into [currency].
///
/// Tokens are other instruments' symbols (their latest unit price, in their own
/// quote currency's major units), currency codes (the latest exchange rate:
/// 1 unit in the base currency) and decimal numbers, combined with `*` and `/`
/// only, left to right. Example for an 18k gram priced from an ounce quote:
/// `XAU * 0.75 / 31.1034768 * USD`.
///
/// Nothing is guessed: a missing leg means no price. The derived quote's date is
/// the oldest leg's date.
@immutable
class PriceFormula {
  const PriceFormula({required this.instrumentId, required this.expr, required this.currency, this.enabled = true});
  final String instrumentId;
  final String expr;
  final Currency currency;
  final bool enabled;
}

/// Why a formula produced no price. [token] names the offending leg.
@immutable
class FormulaProblem {
  const FormulaProblem(this.code, [this.token = '']);

  /// `syntax`, `unknown`, `missing`, `cycle`, `div_zero`, `not_positive`.
  final String code;
  final String token;

  @override
  String toString() => token.isEmpty ? code : '$code:$token';
}

@immutable
class FormulaResult {
  const FormulaResult.ok(this.price, this.asOf, this.legs) : problem = null;
  const FormulaResult.fail(this.problem) : price = null, asOf = null, legs = const [];

  final Money? price;
  final DateTime? asOf;
  final FormulaProblem? problem;

  /// Resolved token names, for showing what the price is made of.
  final List<String> legs;
  bool get ok => price != null;
}

/// Exact BigInt fraction (positive in practice; sign kept for safety).
@immutable
class _Rat {
  _Rat(BigInt n, BigInt d) : num = d.isNegative ? -n : n, den = d.abs();
  final BigInt num;
  final BigInt den;

  static _Rat parse(String s) {
    final parts = s.split('.');
    final frac = parts.length > 1 ? parts[1] : '';
    return _Rat(BigInt.parse('${parts[0]}$frac'), BigInt.from(10).pow(frac.length));
  }

  _Rat operator *(_Rat o) => _Rat(num * o.num, den * o.den);
  _Rat operator /(_Rat o) => _Rat(num * o.den, den * o.num);
  bool get isZero => num == BigInt.zero;

  /// Rounded half away from zero to an integer.
  BigInt round() {
    final neg = num.isNegative;
    final q = (num.abs() * BigInt.two + den) ~/ (den * BigInt.two);
    return neg ? -q : q;
  }
}

abstract final class PriceFormulas {
  static final _token = RegExp(r'\s*([A-Za-z_][A-Za-z0-9_.\-]*|\d+(?:\.\d+)?|[*/×÷])\s*');

  /// Splits [expr] into operands and operators; throws [FormatException].
  static List<String> tokenize(String expr) {
    final s = Digits.normalize(expr).replaceAll('٫', '.').trim();
    if (s.isEmpty) throw const FormatException('empty');
    final out = <String>[];
    var i = 0;
    while (i < s.length) {
      final m = _token.matchAsPrefix(s, i);
      if (m == null) throw FormatException('bad near ${s.substring(i)}');
      final t = m.group(1)!;
      out.add(t == '×' ? '*' : (t == '÷' ? '/' : t));
      i = m.end;
    }
    for (var k = 0; k < out.length; k++) {
      final isOp = out[k] == '*' || out[k] == '/';
      if (isOp != k.isOdd) throw const FormatException('operator');
    }
    if (out.length.isEven) throw const FormatException('dangling');
    return out;
  }

  /// Evaluates every enabled formula. Formulas may reference instruments that
  /// themselves have formulas (chains); cycles fail with `cycle`.
  /// [prices] should be the stored quotes; stored `formula` quotes are ignored
  /// as inputs so a derived price never feeds on its own old value.
  static Map<String, FormulaResult> evaluateAll({
    required List<PriceFormula> formulas,
    required List<Instrument> instruments,
    required List<PriceQuote> prices,
    required CurrencyConverter fx,
  }) {
    final byInst = {
      for (final f in formulas)
        if (f.enabled) f.instrumentId: f,
    };
    final latest = PortfolioValuation.latestPrices([
      for (final p in prices)
        if (p.source != formulaSource) p,
    ]);
    final memo = <String, FormulaResult>{};
    final stack = <String>{};

    Instrument? findInstrument(String token) {
      final t = token.toUpperCase();
      for (final i in instruments) {
        if (!i.archived && i.symbol.isNotEmpty && i.symbol.toUpperCase() == t) return i;
      }
      for (final i in instruments) {
        if (i.symbol.isNotEmpty && i.symbol.toUpperCase() == t) return i;
      }
      for (final i in instruments) {
        if (i.id == token) return i;
      }
      return null;
    }

    late FormulaResult Function(PriceFormula f) eval;

    ({_Rat? value, DateTime? asOf, FormulaProblem? problem}) leg(String token) {
      if (RegExp(r'^\d').hasMatch(token)) return (value: _Rat.parse(token), asOf: null, problem: null);
      final inst = findInstrument(token);
      if (inst != null) {
        final f = byInst[inst.id];
        Money? price;
        DateTime? asOf;
        if (f != null) {
          if (stack.contains(inst.id)) return (value: null, asOf: null, problem: FormulaProblem('cycle', token));
          final r = memo[inst.id] ?? eval(f);
          if (!r.ok) {
            final p = r.problem!;
            return (value: null, asOf: null, problem: p.code == 'cycle' ? p : FormulaProblem('missing', token));
          }
          price = r.price;
          asOf = r.asOf;
        } else {
          final q = latest[inst.id];
          if (q == null) return (value: null, asOf: null, problem: FormulaProblem('missing', token));
          price = q.price;
          asOf = q.asOf;
        }
        return (
          value: _Rat(BigInt.from(price!.minor), BigInt.from(10).pow(price.currency.storageScale)),
          asOf: asOf,
          problem: null,
        );
      }
      final cur = Currency.builtIn.where((c) => c.code == token.toUpperCase()).firstOrNull;
      if (cur != null) {
        if (cur == fx.base) return (value: _Rat(BigInt.one, BigInt.one), asOf: null, problem: null);
        final r = fx.rateFor(cur);
        if (r == null) return (value: null, asOf: null, problem: FormulaProblem('missing', token));
        return (value: _Rat(r.rate.numerator, r.rate.denominator), asOf: r.date, problem: null);
      }
      return (value: null, asOf: null, problem: FormulaProblem('unknown', token));
    }

    eval = (f) {
      final cached = memo[f.instrumentId];
      if (cached != null) return cached;
      stack.add(f.instrumentId);
      FormulaResult result;
      try {
        final tokens = tokenize(f.expr);
        _Rat? acc;
        DateTime? oldest;
        String op = '*';
        result = const FormulaResult.fail(FormulaProblem('syntax'));
        var failed = false;
        final legs = <String>[];
        for (var k = 0; k < tokens.length; k++) {
          if (k.isOdd) {
            op = tokens[k];
            continue;
          }
          final l = leg(tokens[k]);
          if (l.problem != null) {
            result = FormulaResult.fail(l.problem);
            failed = true;
            break;
          }
          if (!RegExp(r'^\d').hasMatch(tokens[k])) legs.add(tokens[k]);
          if (l.asOf != null && (oldest == null || l.asOf!.isBefore(oldest))) oldest = l.asOf;
          final v = l.value!;
          if (acc == null) {
            acc = v;
          } else if (op == '*') {
            acc = acc * v;
          } else {
            if (v.isZero) {
              result = FormulaResult.fail(FormulaProblem('div_zero', tokens[k]));
              failed = true;
              break;
            }
            acc = acc / v;
          }
        }
        if (!failed) {
          final minor = (acc! * _Rat(BigInt.from(10).pow(f.currency.storageScale), BigInt.one)).round();
          if (minor <= BigInt.zero || minor > BigInt.from(1) << 62) {
            result = const FormulaResult.fail(FormulaProblem('not_positive'));
          } else if (oldest == null) {
            // Only constants: not a price from any source, refuse to invent one.
            result = const FormulaResult.fail(FormulaProblem('missing'));
          } else {
            result = FormulaResult.ok(Money(minor.toInt(), f.currency), oldest, legs);
          }
        }
      } on FormatException {
        result = const FormulaResult.fail(FormulaProblem('syntax'));
      }
      stack.remove(f.instrumentId);
      memo[f.instrumentId] = result;
      return result;
    };

    return {for (final f in byInst.values) f.instrumentId: eval(f)};
  }

  /// Source label stored on derived quotes.
  static const formulaSource = 'formula';
}
