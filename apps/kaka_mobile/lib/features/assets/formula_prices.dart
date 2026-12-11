import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:kaka_domain/kaka_domain.dart';

import '../../app/providers.dart';
import '../../core/l10n_x.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/kaka_colors.dart';

/// Re-derives every composite price from the latest stored legs and saves
/// the results as `formula` quotes. Returns how many prices were derived.
Future<int> recomputeFormulaPrices(WidgetRef ref) => recomputeFormulaPricesWith(ref.read);

/// Same, for anything that can read providers (a `ProviderContainer` in tests).
Future<int> recomputeFormulaPricesWith(T Function<T>(ProviderListenable<T> provider) read) async {
  final ref = (read: read);
  final formulas = await ref.read(priceFormulaStoreProvider).getAll();
  if (formulas.isEmpty) return 0;
  final repo = ref.read(portfolioRepositoryProvider);
  final results = PriceFormulas.evaluateAll(
    formulas: formulas,
    instruments: await repo.instruments(),
    prices: await repo.watchPrices().first,
    fx: CurrencyConverter(
      ref.read(settingsProvider).baseUnit.currency,
      await ref.read(exchangeRateRepositoryProvider).getAll(),
    ),
  );
  var n = 0;
  final portfolio = ref.read(portfolioServiceProvider);
  for (final e in results.entries) {
    final r = e.value;
    if (!r.ok) continue;
    await portfolio.setPrice(e.key, r.price!, r.asOf!, source: PriceFormulas.formulaSource);
    n++;
  }
  return n;
}

String formulaProblemText(AppLocalizations l, FormulaProblem p) => switch (p.code) {
  'unknown' => l.formulaUnknown(p.token),
  'missing' => p.token.isEmpty ? l.formulaNeedsPrice : l.formulaMissing(p.token),
  'cycle' => l.formulaCycle,
  'div_zero' => l.formulaDivZero,
  'not_positive' => l.formulaNotPositive,
  _ => l.formulaSyntax,
};

/// Edit (or remove) an instrument's composite price formula, with a live preview.
Future<void> showFormulaDialog(BuildContext context, WidgetRef ref, Instrument i) async {
  final l = context.l10n;
  final f = ref.read(formatProvider);
  final fa = ref.read(settingsProvider).isPersian;
  final existing = (await ref.read(priceFormulaStoreProvider).getAll())
      .where((x) => x.instrumentId == i.id)
      .firstOrNull;
  final instruments = await ref.read(portfolioRepositoryProvider).instruments();
  final prices = await ref.read(portfolioRepositoryProvider).watchPrices().first;
  final rates = await ref.read(exchangeRateRepositoryProvider).getAll();
  final others = await ref.read(priceFormulaStoreProvider).getAll();
  if (!context.mounted) return;
  final ctrl = TextEditingController(text: existing?.expr ?? '');
  var currency = existing?.currency ?? i.quoteCurrency ?? ref.read(settingsProvider).baseUnit.currency;
  final symbols = [
    for (final x in instruments)
      if (x.symbol.isNotEmpty && x.id != i.id && !x.archived) x.symbol,
  ];

  FormulaResult preview() {
    final mine = PriceFormula(instrumentId: i.id, expr: ctrl.text, currency: currency);
    return PriceFormulas.evaluateAll(
      formulas: [
        for (final o in others)
          if (o.instrumentId != i.id) o,
        mine,
      ],
      instruments: instruments,
      prices: prices,
      fx: CurrencyConverter(ref.read(settingsProvider).baseUnit.currency, rates),
    )[i.id]!;
  }

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) {
        final c = KakaColors.of(dialogContext);
        final r = ctrl.text.trim().isEmpty ? null : preview();
        return AlertDialog(
          title: Text('${l.priceFormula} · ${i.name(fa)}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.priceFormulaHelp, style: TextStyle(color: c.textMuted)),
                const SizedBox(height: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: InputDecoration(labelText: l.priceFormula, hintText: 'XAU * 0.75 / 31.1034768 * USD'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<Currency>(
                  initialValue: currency,
                  decoration: InputDecoration(labelText: l.currency),
                  items: [for (final cur in Currency.builtIn) DropdownMenuItem(value: cur, child: Text(f.symbol(cur)))],
                  onChanged: (v) => setState(() => currency = v!),
                ),
                const SizedBox(height: 8),
                Text(
                  l.priceFormulaSymbols([...symbols, for (final cur in Currency.builtIn) cur.code].join(' · ')),
                  style: TextStyle(color: c.textMuted, fontSize: 12),
                ),
                if (r != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    r.ok
                        ? '${f.money(r.price!)} / ${i.unit(fa)} · ${f.date(r.asOf!)}'
                        : formulaProblemText(l, r.problem!),
                    style: TextStyle(color: r.ok ? null : Colors.orange, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await ref.read(priceFormulaStoreProvider).delete(i.id);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: Text(l.formulaRemove),
              ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l.cancel)),
            FilledButton(
              onPressed:
                  r == null || r.problem?.code == 'syntax' || r.problem?.code == 'unknown' || r.problem?.code == 'cycle'
                  ? null
                  : () async {
                      await ref
                          .read(priceFormulaStoreProvider)
                          .upsert(PriceFormula(instrumentId: i.id, expr: ctrl.text.trim(), currency: currency));
                      await recomputeFormulaPrices(ref);
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
              child: Text(l.save),
            ),
          ],
        );
      },
    ),
  );
}
