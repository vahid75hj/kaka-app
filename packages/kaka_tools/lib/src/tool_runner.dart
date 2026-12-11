import 'masking.dart';
import 'package:kaka_domain/kaka_domain.dart';

import 'tool_catalog.dart';

/// A draft produced by a write tool, waiting for the user's approval.
class TransactionDraft {
  const TransactionDraft(this.arguments, {this.tool = 'add_transaction'});

  /// Validated arguments. For `draft_trade` / `record_price` they carry the resolved
  /// `instrument_id`, `qty_minor` (trades), `amount_minor` and `currency`.
  final Map<String, Object?> arguments;

  /// The write tool that produced it: `add_transaction`, `draft_trade` or `record_price`.
  final String tool;
}

/// Executes Kaka tools against the domain. Read tools return JSON-ready maps;
/// write tools only produce drafts handed to [onDraft].
class ToolRunner {
  ToolRunner({
    required this.accounts,
    required this.transactions,
    required this.ledger,
    required this.onDraft,
    this.budgets,
    this.currentMonth,
    this.recurring,
    this.addMonths = gregorianAddMonths,
    this.portfolio,
    this.rates,
    this.baseCurrency = Currency.irr,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  /// Optional: without it the portfolio tools report no holdings.
  final PortfolioRepository? portfolio;

  /// Optional: exchange rates for converting to [baseCurrency].
  final ExchangeRateRepository? rates;
  final Currency baseCurrency;

  /// Optional: without it `list_recurring` returns an empty list.
  final RecurringRepository? recurring;

  /// Month stepping for "next date" (Jalali in the app).
  final MonthAdder addMonths;

  /// The user's calendar month containing a date (Jalali in the app); Gregorian when null.
  final ({DateTime from, DateTime to}) Function(DateTime now)? currentMonth;

  /// Optional: without it `list_budgets` returns an empty list.
  final BudgetRepository? budgets;
  final DateTime Function() _now;

  final AccountRepository accounts;
  final TransactionRepository transactions;
  final LedgerService ledger;
  final Future<void> Function(TransactionDraft draft) onDraft;

  Future<Map<String, Object?>> call(String name, Map<String, Object?> args) async {
    if (!kakaTools.any((t) => t.name == name)) return _error('unknown_tool', name);
    try {
      return switch (name) {
        'list_accounts' => await _listAccounts(),
        'get_balance' => await _getBalance(args['account_id'] as String?),
        'list_transactions' => await _listTransactions(args),
        'summarize_spending' => await _summarize(args),
        'list_budgets' => await _listBudgets(args),
        'list_recurring' => await _listRecurring(),
        'list_holdings' => await _listHoldings(args),
        'portfolio_summary' => await _portfolioSummary(),
        'get_price' => await _getPrice(args),
        'add_transaction' => await _addDraft(args),
        'draft_trade' => await _draftTrade(args),
        'record_price' => await _recordPrice(args),
        _ => _error('unknown_tool', name),
      };
    } on DomainException catch (e) {
      return _error(e.code, e.message);
    } on FormatException catch (e) {
      return _error('bad_arguments', e.message);
    }
  }

  static Map<String, Object?> money(Money m) => {
    'amount_minor': m.minor,
    'currency': m.currency.code,
    'scale': m.currency.storageScale,
    'formatted': MoneyFormatter(
      digits: DigitSystem.latin,
      decimals: m.currency.storageScale,
    ).format(m, DisplayUnit.of(m.currency), persian: false),
  };

  Future<List<Account>> _visible() async => (await accounts.getAll()).where((a) => !a.isSystem).toList();

  Future<Map<String, Object?>> _listAccounts() async => {
    'accounts': [
      for (final a in await _visible())
        {'id': a.id, 'name': a.name, 'type': a.type.name, 'currency': a.currency.code, 'archived': a.archived},
    ],
  };

  Future<Map<String, Object?>> _getBalance(String? id) async {
    final balances = (await ledger.watchBalances().first).where(
      (b) => b.account.type.isBalanceSheet && !b.account.isSystem && (id == null || b.account.id == id),
    );
    return {
      'balances': [
        for (final b in balances) {'account_id': b.account.id, 'name': b.account.name, 'balance': money(b.balance)},
      ],
    };
  }

  Future<Map<String, Object?>> _listTransactions(Map<String, Object?> args) async {
    final from = _date(args['from']);
    final to = _date(args['to'])?.add(const Duration(days: 1));
    final accountId = args['account_id'] as String?;
    final query = (args['query'] as String?)?.toLowerCase();
    final limit = (args['limit'] as int?) ?? 50;
    final byId = {for (final a in await accounts.getAll()) a.id: a};
    final out = <Map<String, Object?>>[];
    for (final t in await transactions.watchRecent(limit: 1000).first) {
      if (t.isVoided) continue;
      if (from != null && t.occurredAt.isBefore(from)) continue;
      if (to != null && !t.occurredAt.isBefore(to)) continue;
      if (accountId != null && !t.postings.any((p) => p.accountId == accountId)) continue;
      final names = t.postings.map((p) => byId[p.accountId]?.name ?? '').join(' ');
      if (query != null && !'${t.note} $names'.toLowerCase().contains(query)) continue;
      out.add({
        'id': t.id,
        'kind': t.kind.name,
        'date': t.occurredAt.toUtc().toIso8601String(),
        'note': t.note,
        'postings': [
          for (final p in t.postings)
            {'account': byId[p.accountId]?.name, 'account_id': p.accountId, 'amount': money(p.amount)},
        ],
      });
      if (out.length >= limit) break;
    }
    return {'transactions': out};
  }

  Future<
    ({
      List<HoldingView> views,
      CurrencyConverter fx,
      Map<String, String> platforms,
      List<Instrument> instruments,
      List<PriceQuote> prices,
      List<PortfolioEvent> events,
    })
  >
  _portfolioState() async {
    final repo = portfolio;
    final fx = CurrencyConverter(baseCurrency, await rates?.getAll() ?? const []);
    if (repo == null) {
      return (
        views: <HoldingView>[],
        fx: fx,
        platforms: <String, String>{},
        instruments: <Instrument>[],
        prices: <PriceQuote>[],
        events: <PortfolioEvent>[],
      );
    }
    final instruments = await repo.instruments();
    final prices = await repo.watchPrices().first;
    final events = await repo.events();
    final r = CostBasis.compute(instruments, events);
    final platforms = {for (final p in await repo.watchPlatforms().first) p.id: p.name};
    return (
      views: PortfolioValuation.views(r, prices, now: _now()),
      fx: fx,
      platforms: platforms,
      instruments: instruments,
      prices: prices,
      events: events,
    );
  }

  /// Annual rate as a percent with one decimal, or null when undefined.
  static double? _pct(double? r) => r == null ? null : (r * 1000).round() / 10;

  static bool _sameHolding(PortfolioEvent e, HoldingView v) =>
      e.instrumentId == v.instrument.id && e.platformId == v.state.platformId && e.currency == v.state.currency;

  Map<String, Object?> _quote(PriceQuote? q, Instrument i) => q == null
      ? {'price': null, 'reason': 'no_price'}
      : {
          'price': money(q.price),
          'per_unit': i.unitEn,
          'as_of': q.asOf.toIso8601String().substring(0, 10),
          'source': q.source,
          'stale': _now().difference(q.asOf) > staleAfterFor(i.assetClass),
        };

  Future<Map<String, Object?>> _listHoldings(Map<String, Object?> args) async {
    final s = await _portfolioState();
    final q = (args['query'] as String?)?.toLowerCase().trim();
    return {
      'base_currency': baseCurrency.code,
      'holdings': [
        for (final v in s.views)
          if (q == null ||
              q.isEmpty ||
              v.instrument.nameEn.toLowerCase().contains(q) ||
              v.instrument.nameFa.contains(q) ||
              v.instrument.symbol.toLowerCase() == q)
            {
              'instrument_id': v.instrument.id,
              'name': v.instrument.nameEn.isEmpty ? v.instrument.nameFa : v.instrument.nameEn,
              if (v.instrument.nameFa.isNotEmpty) 'name_fa': v.instrument.nameFa,
              'symbol': v.instrument.symbol,
              'class': v.instrument.assetClass.name,
              'platform': v.state.platformId == null ? null : s.platforms[v.state.platformId],
              'quantity': Qty.format(v.state.qty, v.instrument.qtyScale),
              'unit': v.instrument.unitEn,
              'cost': money(v.cost),
              'cost_unknown': v.state.costUnknown,
              if (v.averageCost != null) 'average_cost': money(v.averageCost!),
              ..._quote(v.price, v.instrument),
              if (v.marketValue != null) 'market_value': money(v.marketValue!),
              if (v.unrealized(s.fx) != null) 'unrealized_base': money(v.unrealized(s.fx)!),
              'realized': money(v.realized),
              'income': money(v.income),
              'annualized_return_pct': _pct(
                Xirr.solve(
                  Xirr.holdingFlows(s.events.where((e) => _sameHolding(e, v)), v, _now()) ?? const <CashFlow>[],
                ),
              ),
            },
      ],
    };
  }

  Future<Map<String, Object?>> _portfolioSummary() async {
    final s = await _portfolioState();
    final balances = await ledger.watchBalances().first;
    final nw = NetWorth.of(balances, [for (final v in s.views) v.bestValue], s.fx);
    final (holdingsTotal, holdingsUnconverted) = PortfolioValuation.total(s.views, s.fx);
    var unrealized = 0;
    for (final v in s.views) {
      unrealized += v.unrealized(s.fx)?.minor ?? 0;
    }
    final accountsOnly = NetWorth.of(balances, const [], s.fx);
    final xirr = Xirr.portfolioFlows(s.events, s.views, s.fx, _now());
    return {
      'base_currency': baseCurrency.code,
      'net_worth': money(nw.total),
      'accounts_total': money(accountsOnly.total),
      'holdings_value': money(holdingsTotal),
      'unrealized_gain': money(Money(unrealized, baseCurrency)),
      'annualized_return_pct': _pct(Xirr.solve(xirr.flows)),
      'annualized_return_note':
          'Money-weighted (XIRR) over holdings with a price and known cost; each flow at the stored exchange rate '
          'on/before its date${xirr.todayRateUsed ? ' (some older than every stored rate used today\'s rate)' : ''}. '
          'null = not enough data.',
      'annualized_return_skipped_assets': xirr.skipped.length,
      'holdings_count': s.views.length,
      'missing_prices': s.views.where((v) => v.price == null).length,
      'stale_prices': s.views.where((v) => v.isStale).length,
      'not_converted': [
        for (final m in {...nw.unconverted, ...holdingsUnconverted}) money(m),
      ],
      'note':
          'Holdings without a price are counted at cost. Values are approximate; prices come only from the user\'s stored quotes.',
    };
  }

  Future<Instrument?> _findInstrument(String want) async {
    final all = await portfolio?.instruments() ?? const <Instrument>[];
    final w = want.toLowerCase();
    return all.where((i) => !i.archived && (i.symbol.toLowerCase() == w || i.id == want)).firstOrNull ??
        all
            .where(
              (i) =>
                  !i.archived &&
                  ((i.nameEn.isNotEmpty && i.nameEn.toLowerCase().contains(w)) ||
                      (i.nameFa.isNotEmpty && i.nameFa.contains(want))),
            )
            .firstOrNull;
  }

  Currency _currency(Object? code) {
    final c = (code as String?)?.trim().toUpperCase();
    if (c == null || c.isEmpty) return baseCurrency;
    return Currency.byCode(c);
  }

  Future<Map<String, Object?>> _draftTrade(Map<String, Object?> args) async {
    final side = args['side'] as String? ?? '';
    if (side != 'buy' && side != 'sell') return _error('bad_side', side);
    final want = (args['instrument'] as String? ?? '').trim();
    final i = want.isEmpty ? null : await _findInstrument(want);
    if (i == null) return _error('unknown_instrument', want);
    final qty = Qty.parse(args['quantity'] as String? ?? '', i.qtyScale);
    if (qty <= 0) return _error('bad_quantity');
    final cur = _currency(args['currency']);
    final total = AmountParser.parse(args['total'] as String? ?? '', DisplayUnit.of(cur));
    if (total.minor <= 0) return _error('bad_total');
    await onDraft(
      TransactionDraft({
        ...args,
        'instrument_id': i.id,
        'qty_minor': qty,
        'amount_minor': total.minor,
        'currency': cur.code,
      }, tool: 'draft_trade'),
    );
    return {'status': 'pending_user_approval', 'note': 'The user completes and confirms the trade in Questions.'};
  }

  Future<Map<String, Object?>> _recordPrice(Map<String, Object?> args) async {
    final want = (args['instrument'] as String? ?? '').trim();
    final i = want.isEmpty ? null : await _findInstrument(want);
    if (i == null) return _error('unknown_instrument', want);
    final cur = _currency(args['currency']);
    final price = AmountParser.parse(args['price'] as String? ?? '', DisplayUnit.of(cur));
    if (price.minor <= 0) return _error('bad_price');
    // Prices only come from the user: the value must appear in what they wrote.
    if (!userStatedNumber(args['price'] as String? ?? '', args['user_text'] as String? ?? '')) {
      return _error('price_not_stated_by_user', 'ask the user to type the price; never estimate it');
    }
    await onDraft(
      TransactionDraft({
        ...args,
        'instrument_id': i.id,
        'amount_minor': price.minor,
        'currency': cur.code,
      }, tool: 'record_price'),
    );
    return {'status': 'pending_user_approval'};
  }

  /// `true` when the significant digits of [value] appear among the digits of
  /// [userText] (so "90000000" matches "۹۰ میلیون"; zeros and separators ignored).
  static bool userStatedNumber(String value, String userText) {
    String sig(String s) => s
        .split('')
        .map((c) {
          final a = '۰۱۲۳۴۵۶۷۸۹'.indexOf(c);
          final b = '٠١٢٣٤٥٦٧٨٩'.indexOf(c);
          return a >= 0 ? '$a' : (b >= 0 ? '$b' : c);
        })
        .join()
        .replaceAll(RegExp(r'[^1-9]'), '');
    final v = sig(value);
    return v.isNotEmpty && sig(userText).contains(v);
  }

  Future<Map<String, Object?>> _getPrice(Map<String, Object?> args) async {
    final want = (args['instrument'] as String? ?? '').trim();
    if (want.isEmpty) throw const FormatException('instrument required');
    final s = await _portfolioState();
    final w = want.toLowerCase();
    final i =
        s.instruments.where((i) => i.symbol.toLowerCase() == w || i.id == want).firstOrNull ??
        s.instruments
            .where((i) => i.nameEn.toLowerCase().contains(w) || (i.nameFa.isNotEmpty && i.nameFa.contains(want)))
            .firstOrNull;
    if (i == null) return _error('not_found', want);
    final q = PortfolioValuation.latestPrices(s.prices)[i.id];
    return {'instrument_id': i.id, 'name': i.nameEn.isEmpty ? i.nameFa : i.nameEn, 'symbol': i.symbol, ..._quote(q, i)};
  }

  Future<Map<String, Object?>> _listRecurring() async {
    final names = {for (final a in await accounts.getAll()) a.id: a.name};
    return {
      'recurring': [
        for (final r in await recurring?.getAll() ?? const <RecurringRule>[])
          {
            'kind': r.isTransfer ? 'transfer' : (r.isExpense ? 'expense' : 'income'),
            'amount': money(r.amount),
            'account': names[r.accountId],
            if (r.isTransfer) 'to_account': names[r.toAccountId],
            if (r.category != null) 'category': r.category,
            if (r.note.isNotEmpty) 'note': Masking.text(r.note),
            'every': r.every.name,
            'next': Recurrence.next(r, addMonths).toIso8601String().substring(0, 10),
            'active': r.active,
          },
      ],
    };
  }

  Future<Map<String, Object?>> _listBudgets(Map<String, Object?> args) async {
    final now = _now();
    final month =
        currentMonth?.call(now) ?? (from: DateTime(now.year, now.month), to: DateTime(now.year, now.month + 1));
    final from = _date(args['from']) ?? month.from;
    final to =
        _date(args['to'])?.add(const Duration(days: 1)) ??
        (args['from'] == null ? month.to : DateTime(from.year, from.month + 1));
    final list = await budgets?.getAll() ?? const <Budget>[];
    final byId = {for (final a in await accounts.getAll()) a.id: a};
    final spent = <String, int>{};
    for (final t in await transactions.watchRecent(limit: 100000).first) {
      if (t.isVoided || t.occurredAt.isBefore(from) || !t.occurredAt.isBefore(to)) continue;
      for (final p in t.postings) {
        final a = byId[p.accountId];
        if (a?.type != AccountType.expense) continue;
        final k = '${a!.name}|${p.amount.currency.code}';
        spent[k] = (spent[k] ?? 0) + p.amount.minor;
      }
    }
    return {
      'from': from.toIso8601String().substring(0, 10),
      'to': to.subtract(const Duration(days: 1)).toIso8601String().substring(0, 10),
      'budgets': [
        for (final b in list)
          () {
            final s = Money(spent['${b.category}|${b.limit.currency.code}'] ?? 0, b.limit.currency);
            return {
              'category': b.category,
              'limit': money(b.limit),
              'spent': money(s),
              'remaining': money(b.limit - s),
              'over': s.minor > b.limit.minor,
            };
          }(),
      ],
    };
  }

  Future<Map<String, Object?>> _summarize(Map<String, Object?> args) async {
    final from = _date(args['from']) ?? (throw const FormatException('from is required'));
    final to = (_date(args['to']) ?? (throw const FormatException('to is required'))).add(const Duration(days: 1));
    final byId = {for (final a in await accounts.getAll()) a.id: a};
    final totals = <String, Map<String, int>>{};
    for (final t in await transactions.watchRecent(limit: 100000).first) {
      if (t.isVoided || t.occurredAt.isBefore(from) || !t.occurredAt.isBefore(to)) continue;
      for (final p in t.postings) {
        final a = byId[p.accountId];
        if (a?.type != AccountType.expense) continue;
        totals
            .putIfAbsent(p.amount.currency.code, () => {})
            .update(a!.name, (v) => v + p.amount.minor, ifAbsent: () => p.amount.minor);
      }
    }
    return {
      'by_currency': {
        for (final e in totals.entries)
          e.key: {for (final c in e.value.entries) c.key: money(Money(c.value, Currency.byCode(e.key)))},
      },
    };
  }

  Future<Map<String, Object?>> _addDraft(Map<String, Object?> args) async {
    final visible = {for (final a in await _visible()) a.id: a};
    final account = visible[args['account_id'] as String? ?? ''];
    if (account == null || account.archived || account.isSystem || !account.type.isBalanceSheet) {
      return _error('unknown_account', args['account_id'] as String?);
    }
    final kind = args['kind'] as String? ?? 'expense';
    if (!const {'expense', 'income', 'transfer'}.contains(kind)) return _error('bad_kind', kind);
    if (kind == 'transfer') {
      final to = visible[args['to_account_id'] as String? ?? ''];
      if (to == null || to.archived || to.isSystem || !to.type.isBalanceSheet) {
        return _error('unknown_to_account', args['to_account_id'] as String?);
      }
      if (to.id == account.id) return _error('same_account');
      // Exchanges need the received amount too; the user records those by hand.
      if (to.currency != account.currency) return _error('cross_currency_transfer', 'record exchanges in Kaka');
    }
    // Validate the amount now so the model gets immediate feedback.
    AmountParser.parse(args['amount'] as String? ?? '', DisplayUnit.of(account.currency));
    await onDraft(TransactionDraft(Map.of(args)));
    return {'status': 'pending_user_approval'};
  }

  static DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

  static Map<String, Object?> _error(String code, [String? detail]) => {
    'error': {'code': code, 'detail': ?detail},
  };
}
