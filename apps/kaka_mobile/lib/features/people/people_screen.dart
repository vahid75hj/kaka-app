import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kaka_domain/kaka_domain.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/l10n_x.dart';
import '../../core/money_input.dart';
import '../../theme/kaka_colors.dart';

final debtServiceProvider = Provider<DebtService>((ref) => DebtService(ref.watch(ledgerProvider)));

/// Money between you and other people. Each person is a ledger account, so
/// net worth includes it and any payment can be voided from its history.
class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = KakaColors.of(context);
    final f = ref.watch(formatProvider);
    final people = (ref.watch(balancesProvider).value ?? const <AccountBalance>[])
        .where((b) => b.account.role != AccountRole.normal && !b.account.archived)
        .toList();
    Widget section(String title, AccountRole role) {
      final list = people.where((b) => b.account.role == role).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (list.isEmpty) Text('—', style: TextStyle(color: c.textMuted)),
          for (final b in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(role == AccountRole.receivable ? Icons.call_received : Icons.call_made),
              title: Text(b.account.name),
              subtitle: Text(
                DebtService.outstanding(b.account, b.balance).isZero
                    ? l.debtSettled
                    : f.money(DebtService.outstanding(b.account, b.balance)),
              ),
              onTap: () => _actions(context, ref, b),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.people)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDebtDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l.debtNew),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l.peopleHint, style: TextStyle(color: c.textMuted)),
          ),
          section(l.debtTheyOwe, AccountRole.receivable),
          section(l.debtIOwe, AccountRole.payable),
        ],
      ),
    );
  }

  Future<void> _actions(BuildContext context, WidgetRef ref, AccountBalance b) async {
    final l = context.l10n;
    final owed = DebtService.outstanding(b.account, b.balance);
    final receivable = b.account.role == AccountRole.receivable;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!owed.isZero)
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: Text(receivable ? l.debtGotBack : l.debtPaidBack),
                onTap: () {
                  Navigator.pop(ctx);
                  showDebtDialog(context, ref, existing: b, settle: true);
                },
              ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: Text(receivable ? l.debtLendMore : l.debtBorrowMore),
              onTap: () {
                Navigator.pop(ctx);
                showDebtDialog(context, ref, existing: b);
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(l.debtHistory),
              subtitle: Text(l.debtHistoryHint),
              onTap: () {
                Navigator.pop(ctx);
                context.push(Routes.filteredTransactions, extra: TransactionQuery(accountId: b.account.id));
              },
            ),
            if (owed.isZero)
              ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: Text(l.archive),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ref.read(ledgerProvider).setArchived(b.account, true);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// New person balance, more of the same, or a (partial) settlement.
Future<void> showDebtDialog(
  BuildContext context,
  WidgetRef ref, {
  AccountBalance? existing,
  bool settle = false,
}) async {
  final l = context.l10n;
  final f = ref.read(formatProvider);
  final name = TextEditingController();
  final amount = TextEditingController();
  var role = existing?.account.role ?? AccountRole.receivable;
  var currency = existing?.account.currency ?? ref.read(settingsProvider).baseUnit.currency;
  Account? cash;
  String? error;
  final cashAccounts = (ref.read(balancesProvider).value ?? const <AccountBalance>[])
      .map((b) => b.account)
      .where((a) => a.type.isBalanceSheet && !a.isSystem && !a.archived && a.role == AccountRole.normal)
      .toList();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) {
        final usable = cashAccounts.where((a) => a.currency == currency).toList();
        if (cash != null && !usable.contains(cash)) cash = null;
        final title = existing == null
            ? l.debtNew
            : settle
            ? (role == AccountRole.receivable ? l.debtGotBack : l.debtPaidBack)
            : (role == AccountRole.receivable ? l.debtLendMore : l.debtBorrowMore);
        return AlertDialog(
          title: Text(existing == null ? title : '$title · ${existing.account.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null) ...[
                  SegmentedButton<AccountRole>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: AccountRole.receivable, label: Text(l.debtTheyOweShort)),
                      ButtonSegment(value: AccountRole.payable, label: Text(l.debtIOweShort)),
                    ],
                    selected: {role},
                    onSelectionChanged: (v) => setState(() => role = v.first),
                  ),
                  TextField(
                    controller: name,
                    decoration: InputDecoration(labelText: l.debtPerson),
                  ),
                  DropdownButtonFormField<Currency>(
                    initialValue: currency,
                    decoration: InputDecoration(labelText: l.currency),
                    items: [
                      for (final cur in Currency.builtIn) DropdownMenuItem(value: cur, child: Text(f.symbol(cur))),
                    ],
                    onChanged: (v) => setState(() => currency = v!),
                  ),
                ],
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l.amount, suffixText: f.symbol(currency), errorText: error),
                ),
                DropdownButtonFormField<Account?>(
                  initialValue: cash,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: settle != (role == AccountRole.payable) ? l.receiveInto : l.payFrom,
                  ),
                  items: [
                    if (existing == null) DropdownMenuItem(value: null, child: Text(l.debtNoMoneyMoves)),
                    for (final a in usable) DropdownMenuItem(value: a, child: Text(a.name)),
                  ],
                  onChanged: (v) => setState(() => cash = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l.cancel)),
            FilledButton(
              onPressed: () async {
                final debts = ref.read(debtServiceProvider);
                try {
                  final m = parseUserMoney(f, amount.text, currency);
                  if (existing == null) {
                    await debts.open(person: name.text, role: role, currency: currency, amount: m, cash: cash);
                  } else {
                    if (cash == null) throw const DomainException('debt.cash_required');
                    if (settle) {
                      await debts.settle(
                        existing.account,
                        m,
                        cash: cash!,
                        outstanding: DebtService.outstanding(existing.account, existing.balance),
                      );
                    } else {
                      await debts.increase(existing.account, m, cash: cash!);
                    }
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } on DomainException catch (e) {
                  setState(
                    () => error = switch (e.code) {
                      'debt.over_settle' => l.debtOverSettle,
                      'debt.cash_required' => l.debtCashRequired,
                      'account.name_required' => l.debtPersonRequired,
                      _ => l.errAmount,
                    },
                  );
                } on FormatException {
                  setState(() => error = l.errAmount);
                }
              },
              child: Text(l.save),
            ),
          ],
        );
      },
    ),
  );
  name.dispose();
  amount.dispose();
}
