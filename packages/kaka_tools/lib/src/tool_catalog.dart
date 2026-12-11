import 'tool_spec.dart';

/// Version of the tool contract. Breaking change = a new tool, never an edit.
const toolsVersion = 1;

const _date = {'type': 'string', 'format': 'date', 'description': 'ISO-8601 date (Gregorian), e.g. 2026-10-23'};

/// The tools Kaka offers to any AI. `schema/tools.v1.json` is generated from this list.
const kakaTools = <ToolSpec>[
  ToolSpec(
    name: 'list_accounts',
    description: 'List the user\'s accounts (wallets, bank accounts, cards) with id, name, type and currency.',
    access: ToolAccess.read,
    inputSchema: {'type': 'object', 'properties': {}, 'additionalProperties': false},
  ),
  ToolSpec(
    name: 'get_balance',
    description:
        'Current balance of one account, or of all accounts when account_id is omitted. '
        'Amounts are integers in minor units: value = amount_minor / 10^scale.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'account_id': {'type': 'string'},
      },
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'list_transactions',
    description: 'Transactions, newest first, optionally filtered by date range, account and text.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'from': _date,
        'to': _date,
        'account_id': {'type': 'string'},
        'query': {'type': 'string', 'description': 'Matches note or category/account name'},
        'limit': {'type': 'integer', 'minimum': 1, 'maximum': 200, 'default': 50},
      },
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'summarize_spending',
    description: 'Total expenses per category between two dates, per currency.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {'from': _date, 'to': _date},
      'required': ['from', 'to'],
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'list_budgets',
    description:
        'Monthly spending limits per expense category with what was spent in the range '
        '(default: the current calendar month) and what is left. Spent counts only the budget currency.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {'from': _date, 'to': _date},
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'list_recurring',
    description:
        'Repeating transactions the user set up (rent, salary, subscriptions): amount, account, category, '
        'weekly/monthly, the next date and whether it is paused. Use it for fixed monthly costs.',
    access: ToolAccess.read,
    inputSchema: {'type': 'object', 'properties': {}, 'additionalProperties': false},
  ),
  ToolSpec(
    name: 'add_transaction',
    description: 'Propose a new expense, income or transfer. Nothing is recorded until the user approves it in Kaka.',
    access: ToolAccess.writeDraft,
    inputSchema: {
      'type': 'object',
      'properties': {
        'kind': {
          'type': 'string',
          'enum': ['expense', 'income', 'transfer'],
        },
        'amount': {'type': 'string', 'description': 'Decimal amount in the account currency, e.g. "12.50"'},
        'account_id': {'type': 'string'},
        'to_account_id': {'type': 'string', 'description': 'Only for transfers'},
        'category': {'type': 'string'},
        'date': _date,
        'note': {'type': 'string'},
      },
      'required': ['kind', 'amount', 'account_id'],
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'list_holdings',
    description:
        'Investments the user holds (gold, coins, crypto, shares…): quantity as a decimal string, '
        'cost, average cost, latest stored price with its date and source (null when none — never guess), '
        'market value, unrealized and realized gain, income. Money uses amount_minor / 10^scale.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'query': {'type': 'string', 'description': 'Matches name or symbol'},
      },
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'portfolio_summary',
    description:
        'Net worth in the base currency: account balances (including money people owe / are owed), '
        'holdings value, unrealized gain, how many prices are old or missing, and amounts that could not be '
        'converted for lack of an exchange rate, and the annualized return (XIRR, percent; null = not enough data).',
    access: ToolAccess.read,
    inputSchema: {'type': 'object', 'properties': {}, 'additionalProperties': false},
  ),
  ToolSpec(
    name: 'get_price',
    description:
        'Latest stored unit price of an instrument (by symbol or name) with as_of date and source. '
        'Returns price null when Kaka has none; never estimate a price yourself.',
    access: ToolAccess.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'instrument': {'type': 'string', 'description': 'Symbol (BTC, XAU) or name'},
      },
      'required': ['instrument'],
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'draft_trade',
    description:
        'Propose a buy or sell of an investment the user described. Nothing is recorded: a draft appears in '
        'Questions and the user picks the cash account, fee and confirms. Use only numbers the user gave.',
    access: ToolAccess.writeDraft,
    inputSchema: {
      'type': 'object',
      'properties': {
        'side': {
          'type': 'string',
          'enum': ['buy', 'sell'],
        },
        'instrument': {'type': 'string', 'description': 'Symbol or name of an existing asset'},
        'quantity': {'type': 'string', 'description': 'Decimal quantity, e.g. "0.5"'},
        'total': {'type': 'string', 'description': 'Total paid / received, decimal in currency'},
        'currency': {'type': 'string', 'description': 'ISO code; defaults to the base currency'},
        'date': _date,
        'note': {'type': 'string'},
      },
      'required': ['side', 'instrument', 'quantity', 'total'],
      'additionalProperties': false,
    },
  ),
  ToolSpec(
    name: 'record_price',
    description:
        'Propose a unit price the USER stated (e.g. "coin is 90 million today"). Never invent, estimate or look up '
        'a price: user_text must be the user\'s own words containing the number. Saved only after the user confirms.',
    access: ToolAccess.writeDraft,
    inputSchema: {
      'type': 'object',
      'properties': {
        'instrument': {'type': 'string', 'description': 'Symbol or name of an existing asset'},
        'price': {'type': 'string', 'description': 'Unit price, decimal in currency'},
        'currency': {'type': 'string', 'description': 'ISO code; defaults to the base currency'},
        'date': _date,
        'user_text': {'type': 'string', 'description': 'The user\'s words that state this price'},
      },
      'required': ['instrument', 'price', 'user_text'],
      'additionalProperties': false,
    },
  ),
];
