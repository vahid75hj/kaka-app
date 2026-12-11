import '../failures.dart';
import '../money/currency.dart';
import '../money/money.dart';
import 'account.dart';
import 'ledger_service.dart';

/// Money between you and other people, kept as ordinary ledger accounts:
/// a receivable is an asset ("Ali owes me"), a payable a liability ("I owe Sara").
/// Every movement is a normal transfer, so it can be voided like any other and
/// net worth includes it automatically.
class DebtService {
  DebtService(this._ledger);
  final LedgerService _ledger;

  /// Starts a person balance. With [cash], money really moves now (you lend
  /// from / borrow into that account); without it, [amount] is an existing debt.
  Future<Account> open({
    required String person,
    required AccountRole role,
    required Currency currency,
    Money? amount,
    Account? cash,
    DateTime? at,
    String note = '',
  }) async {
    if (role == AccountRole.normal) throw const DomainException('debt.bad_role');
    if (amount != null && (amount.isNegative || amount.currency != currency)) {
      throw const DomainException('amount.not_positive');
    }
    final type = role == AccountRole.receivable ? AccountType.asset : AccountType.liability;
    final withCash = cash != null && amount != null && !amount.isZero;
    final account = await _ledger.createAccount(
      name: person,
      type: type,
      currency: currency,
      role: role,
      openingBalance: withCash ? null : amount,
    );
    if (withCash) await increase(account, amount, cash: cash, at: at, note: note);
    return account;
  }

  /// Lend more (receivable) or borrow more (payable) through [cash].
  Future<void> increase(Account debt, Money amount, {required Account cash, DateTime? at, String note = ''}) async {
    _check(debt, amount, cash);
    await (debt.role == AccountRole.receivable
        ? _ledger.recordTransfer(from: cash, to: debt, amount: amount, at: at, note: note)
        : _ledger.recordTransfer(from: debt, to: cash, amount: amount, at: at, note: note));
  }

  /// Part or all of the balance is paid back through [cash]. [outstanding] is
  /// the current amount owed (positive); paying more than that is refused.
  Future<void> settle(
    Account debt,
    Money amount, {
    required Account cash,
    required Money outstanding,
    DateTime? at,
    String note = '',
  }) async {
    _check(debt, amount, cash);
    if (amount.minor > outstanding.minor) throw const DomainException('debt.over_settle');
    await (debt.role == AccountRole.receivable
        ? _ledger.recordTransfer(from: debt, to: cash, amount: amount, at: at, note: note)
        : _ledger.recordTransfer(from: cash, to: debt, amount: amount, at: at, note: note));
  }

  /// Amount still owed, always positive, from the account's ledger balance.
  static Money outstanding(Account debt, Money balance) =>
      debt.role == AccountRole.payable ? Money(-balance.minor, balance.currency) : balance;

  void _check(Account debt, Money amount, Account cash) {
    if (debt.role == AccountRole.normal) throw const DomainException('debt.bad_role');
    if (amount.isNegative || amount.isZero) throw const DomainException('amount.not_positive');
    if (amount.currency != debt.currency || cash.currency != debt.currency) {
      throw const DomainException('transfer.currency_mismatch');
    }
  }
}
