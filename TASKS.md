# Kaka — task backlog

Source of truth for scope: [`docs/architecture-v4.md`](docs/architecture-v4.md) (Persian).
Phases: **MVP-1** = first usable APK · **MVP-2** = v0.1 feature-complete · **Later** = v0.2+.

## MVP-1 — usable vertical slice (now)

### Foundation
- [x] Monorepo with Dart pub workspaces (+ Melos scripts)
- [x] `kaka_domain`: `Money` (integer minor units), `Currency` (IRR, USD, EUR, AED), `DisplayUnit` (IRT = toman display unit of rial)
- [x] `kaka_domain`: double-entry ledger — accounts, postings, per-currency balance rule, factories for income / expense / transfer / opening balance, void (never delete)
- [x] `kaka_domain`: `AmountParser` (Persian/Arabic/Latin digits, separators) and `MoneyFormatter` (digits, separators, display decimals, rounding on display only)
- [x] `kaka_data`: Drift on SQLite3MultipleCiphers, key in Android Keystore (flutter_secure_storage); refuses to run without the cipher build
- [x] `kaka_data`: account / transaction / settings repositories, atomic transaction + postings writes
- [x] Unit tests: Money, toman display, parser, posting balance, ledger service, encrypted DB (wrong key fails)

### App (`apps/kaka_mobile`)
- [x] Riverpod state, go_router navigation, gen-l10n fa + en with RTL/LTR
- [x] Theme via `ThemeExtension` (`KakaColors`): light/dark/system × monochrome (default), orange, lime, blue; Vazirmatn font
- [x] Onboarding: language → calendar & digits (live preview) → base currency & decimals → first account
- [x] Home: net worth in base currency, other currencies listed separately, this-month income/expense, accounts strip, recent transactions
- [x] Accounts: create (with opening balance, any currency), rename, archive/restore
- [x] Add transaction: expense / income / transfer, category chips, date, note
- [x] Transactions list; long-press to void (kept crossed-out in history)
- [x] Settings: theme, accent, language, calendar, digits, base currency, decimals
- [x] Widget test: Persian onboarding → toman account on home

### Repo
- [x] MIT `LICENSE`, bilingual `README.md`, this `TASKS.md`
- [x] GitHub Actions: format, analyze, test, build APK artifact

### Shared packages (scaffolded early so the shape is fixed)
- [x] `kaka_tools`: tool catalog (`list_accounts`, `get_balance`, `list_transactions`, `summarize_spending`, `add_transaction` as draft-only) + `ToolRunner` + generated `schema/tools.v1.json`
- [x] `kaka_sms`: declarative parser engine + `sms-parsers.v1.json` (Melli, Mellat, Saderat, Tejarat, Pasargad as `needs_samples`)
- [x] `kaka_ai`: `AiProvider`, `OpenAiCompatProvider` (+ Ollama), `NoAiProvider`, on-device runtime contract, model catalog with merge, on-device tool loop

## MVP-2 — v0.1 complete
- [x] App lock (device biometric / PIN via `local_auth`, opt-in so nobody is locked out; 30 s grace) — `FLAG_SECURE` still open
- [x] Jalali date picker (Saturday-first grid; Material picker for Gregorian)
- [x] Category management screen (add / rename / archive across currencies) + custom category icons (30 icons, shared across currencies, shown in chips and lists)
- [x] Question queue (`drafts` table, schema v2) for drafts from SMS / share / paste; confirm-by-review, discard, dedup key
- [x] Share-in (`ACTION_SEND`, `ACTION_PROCESS_TEXT`) + paste SMS → SMS parser → question queue
- [x] SMS parser rework (v0.3.0): normalization (ك/ي, bidi marks, `*`), verified templates from real samples (Melli, Saderat, Tejarat, **Mehr Iran**), heuristic fallback with confidence, MMDD dates with year inferred from receive time — Mellat/Pasargad still `needs_samples`
- [x] Opt-in automatic SMS reading (READ_SMS/RECEIVE_SMS asked only when enabled): 30-day first scan, incremental scan on resume, live receiver while the app runs; off = no reading, receiver stopped
- [x] Sender ↔ account linking (sender default account + account-number links, suffix and dashed-form matching); only linked senders are read
- [x] Bank balance vs ledger mismatch hint on drafts
- [x] Background SMS when the app is closed (opt-in): manifest receiver disabled by default, app-private pending queue, WorkManager → headless Dart `smsBackgroundMain` → drafts + notification; app drains leftovers on open — untested on a device
- [x] "Learn a new bank" flow (diff 3–5 samples into a template)
- [~] CI workflow written (`docs/ci/ci.yml`: format, analyze, package + catalog tests, app tests) — must be moved into `.github/workflows/` with a `workflow`-scoped token; old template workflows still fail
- [x] Encrypted `.kaka` backup (Argon2id m=19 MiB t=2 + XChaCha20-Poly1305, header as AAD) via share sheet; restore via file picker + backup reminder (home card, every 7/14/30 days or off, last backup date)
- [x] Exchange rates (manual, per date) and cross-currency exchange via `FX:<cur>` accounts — public rate source still open
- [x] Net worth converted to base currency with rate date / "stale" label
- [x] Gold & coins as assets (`asset_holdings`), valued by manual / latest price
- [x] Monthly report by category; Share-out CSV / summary + ready-made prompt
- [x] BYO-AI settings screen (OpenAI-compatible key in secure storage, Ollama URL, none) + chat tab using `ToolLoop` + card/IBAN masking
- [x] Edit transaction (void-and-replace), FLAG_SECURE toggle — v0.4.0
- [x] Asset buy/sell can pay from / receive into an account (`asset` kind via `Assets:<cur>`), history + void together (schema v5)
- [x] AI transfer drafts: real from → to transfer drafts + suggested category (drafts v5 columns), tool validates target / currency / system accounts
- [x] Transaction search & filters (text, kind, account, date range) — edit-by-void-and-replace still open
- [x] Release signing + split-per-ABI APKs on GitHub Releases; F-Droid fastlane metadata (fa/en) + draft fdroiddata recipe (`docs/fdroid`) — CI signing on tags still open
- [x] Real app icon (adaptive + monochrome, notification icon)
- [x] `CONTRIBUTING.md` (add a bank / model / language), `SECURITY.md`, issue templates

- [x] UX: empty states with actions (queue, transactions, rates), first-run "getting started" checklist (RTL-checked)

- [x] Monthly budgets per expense category (base currency, pace warning, home card, follows renames, in backups; schema v5)

- [x] CSV import: bank statements (fa/en headers, debit/credit or signed amount, Jalali dates, Persian digits, rial/toman), Kaka export round-trip, duplicate skip, preview, undo

- [x] Repeating transactions (weekly/monthly, Jalali-aware day of month, queued for confirmation on start/resume, pause skips missed, rename-aware, in backups)

- [x] v0.5.0 pre-release (budgets, recurring, CSV import, eval)

- [x] Excel (.xlsx) import (first sheet, shared strings, serial dates) through the CSV pipeline
- [x] Pending background SMS encrypted at rest (Keystore AES-GCM)

- [x] v0.5.1: xlsx import, repeat from transaction, coming-up card, budget limits in report, list_recurring tool, encrypted pending SMS, full-history fixes

- [x] v0.6.0 portfolio core (docs/portfolio-design.md phase 1): generic instruments (any class/unit/decimals/currency, starter catalog), append-only portfolio events, weighted-average + FIFO cost engine with unknown cost, holdings accounts at cost + realized gain in the ledger, back-dated/void re-posting, swap, gifts, income, split, adjust, manual prices with staleness, schema v6 (pre-v6 ledgers refused with a fresh-start screen, no migration)
- [x] v0.7.0 portfolio phase 2: platforms, transfers between places, allocation chart (type/place), daily valuation snapshots + value chart
- [x] Composite price formulas (symbols × rates × numbers, exact, dated by oldest leg, schema v8) — v0.8.2
- [x] Custom price-source editor (create/edit/copy JSON, CSV, HTML sources; one-shot test preview; export)
- [x] People balances: money others owe you / you owe (record, partial settle, void, in net worth; schema v9)
- [x] Platform fee profiles (default buy fee / sell fee+tax %, pre-filled in buy/sell forms; schema v10)
- [x] Opt-in price-source list update from GitHub (manual check, validated, newer only, never overrides user sources)
- [x] AI/MCP portfolio read tools: list_holdings, portfolio_summary, get_price (+6 eval cases)
- [x] AI draft_trade / record_price → drafts in Questions only (price must appear in the user's words; schema v11) + 13 eval cases
- [x] XIRR annualized return per holding and for the portfolio (each flow at the stored FX rate on/before its date, latest rate as labelled fallback; holdings without price / with unknown cost are left out and counted)
- [x] Monthly portfolio report (bought/sold/realized/income/fees per asset) + all-events CSV via share sheet
- [x] Trade CSV import: column mapping (en/fa, exchange exports, pairs), preview, duplicates skipped, all-or-nothing batch with Undo (voids the batch)
- [ ] later: platform-linked cash accounts, loans module, real-device QA
- [ ] Portfolio later: price-source catalog (online, opt-in), AI/MCP portfolio tools, Sheets tabs, broker/exchange CSV import, XIRR

## Later (v0.2+)
- [~] On-device models: catalog (3 open Qwen models, real sha256/sizes), resumable mirror-aware sha256-verified downloader, device fit check — runtime adapter (`flutter_edge_ai`, ex-flutter_gemma) pending device testing, see `docs/on-device-models.md`
- [ ] Fill `model_catalog/catalog.v1.json` after on-device benchmark
- [x] `tools/kaka_mcp`: read-only desktop MCP server (stdio) over `.kaka` backups (RAM-only, masked, password via env/file)
- [ ] Google Sheets mirror + Inbox tab (`drive.file`), `kaka-mcp --sheet`
- [x] Persian eval set (30 cases) + `tools/kaka_eval` runner; CI recipe in docs/ci/eval.yml (not yet run on a real model)
- [ ] llama.cpp (GGUF) runtime, Android AppFunctions, iOS/desktop, LAN/QR transfer

## Spikes / open questions
- [ ] Sheets API reachability from Iran (with/without VPN)
- [ ] Free, stable rate sources (international + Iranian open market)
- [ ] Do ChatGPT/Claude connectors support writing to Sheets?

- [ ] deferred: background price schedule — WorkManager crashed the app on Galaxy S21 FE (Android 16); do not reintroduce without a device test
- [ ] later (owner decision): loan module

- [x] 0.9.1: Excel import for everything — Simple (one Transactions tab) and Full (multi-tab workbook, fa/en tab+column names, Google Sheets xlsx), templates in-app + docs/import-templates, docs/import.md, batch undo.
- [ ] Export current data in the Full template layout (round-trip backup to Excel).
