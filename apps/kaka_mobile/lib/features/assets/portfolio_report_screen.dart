import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kaka_domain/kaka_domain.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/l10n_x.dart';
import '../../core/widgets.dart';
import '../../theme/kaka_colors.dart';
import 'asset_ui.dart';

/// Events CSV text for every asset event (voided ones marked).
String buildEventsCsv(ProviderContainer ref) {
  final events = ref.read(portfolioEventsProvider).value ?? const <PortfolioEvent>[];
  final instruments = {for (final i in ref.read(instrumentsProvider).value ?? const <Instrument>[]) i.id: i};
  final platforms = {for (final p in ref.read(platformsProvider).value ?? const <AssetPlatform>[]) p.id: p.name};
  return PortfolioEventCsv.build(events, instruments, platforms, persian: ref.read(settingsProvider).isPersian);
}

/// One month of asset activity: bought, sold, income, fees and realized gain per asset.
class PortfolioReportScreen extends ConsumerStatefulWidget {
  const PortfolioReportScreen({super.key});

  @override
  ConsumerState<PortfolioReportScreen> createState() => _PortfolioReportScreenState();
}

class _PortfolioReportScreenState extends ConsumerState<PortfolioReportScreen> {
  late DateTime _month = ref.read(formatProvider).startOfMonth(DateTime.now());

  Future<void> _export() async {
    final csv = buildEventsCsv(ProviderScope.containerOf(context, listen: false));
    final file = File('${(await getTemporaryDirectory()).path}/kaka-asset-events.csv');
    await file.writeAsString(csv, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'text/csv')]));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = KakaColors.of(context);
    final f = ref.watch(formatProvider);
    final s = ref.watch(settingsProvider);
    final fa = s.isPersian;
    final hide = s.hideAmounts;
    final end = f.addMonths(_month, 1);
    final report = PortfolioMonthReport.build(
      ref.watch(instrumentsProvider).value ?? const <Instrument>[],
      ref.watch(portfolioEventsProvider).value ?? const <PortfolioEvent>[],
      ref.watch(converterProvider),
      from: _month,
      to: end,
    );
    String m(int v, {bool signed = false}) => moneyOrHidden(f, Money(v, report.base), signed: signed, hide: hide);
    Widget line(String k, String v, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(k, style: TextStyle(color: c.textMuted)),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: AmountText(v, color: color),
            ),
          ),
        ],
      ),
    );
    Color gainColor(int v) => v >= 0 ? c.positive : c.negative;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.portfolioReport),
        actions: [
          IconButton(tooltip: l.exportEventsCsv, icon: const Icon(Icons.ios_share_rounded), onPressed: _export),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l.previousMonth,
                icon: Icon(fa ? Icons.chevron_right_rounded : Icons.chevron_left_rounded),
                onPressed: () => setState(() => _month = f.addMonths(_month, -1)),
              ),
              Expanded(
                child: Text(
                  f.monthTitle(_month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: l.nextMonth,
                icon: Icon(fa ? Icons.chevron_left_rounded : Icons.chevron_right_rounded),
                onPressed: () => setState(() => _month = f.addMonths(_month, 1)),
              ),
            ],
          ),
          KCard(
            child: Column(
              children: [
                line(l.bought, m(report.bought)),
                line(l.sold, m(report.sold)),
                line(l.realizedGain, m(report.realized, signed: true), color: gainColor(report.realized)),
                line(l.investmentIncome, m(report.income)),
                line(l.feesPaid, m(report.fees)),
              ],
            ),
          ),
          for (final u in report.unconverted)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '+ ${moneyOrHidden(f, u, hide: hide)} (${l.noRate})',
                style: TextStyle(color: c.negative, fontSize: 12),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l.portfolioReportNote, style: TextStyle(color: c.textMuted, fontSize: 12)),
          ),
          if (report.todayRateUsed)
            Text(l.todayRateFallback, style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
          const SizedBox(height: 12),
          if (report.rows.isEmpty)
            Text(l.noPortfolioActivity, style: TextStyle(color: c.textMuted))
          else
            for (final r in report.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: KCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(classIcon(r.instrument.assetClass), size: 20, color: c.accentText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(r.instrument.name(fa), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text(f.digits(l.eventCount('${r.events}')), style: TextStyle(color: c.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (r.bought != 0) line(l.bought, m(r.bought)),
                      if (r.sold != 0) line(l.sold, m(r.sold)),
                      if (r.realized != 0)
                        line(l.realizedGain, m(r.realized, signed: true), color: gainColor(r.realized)),
                      if (r.income != 0) line(l.investmentIncome, m(r.income)),
                      if (r.fees != 0) line(l.feesPaid, m(r.fees)),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.table_view_outlined),
            label: Text(l.exportEventsCsv),
          ),
        ],
      ),
    );
  }
}
