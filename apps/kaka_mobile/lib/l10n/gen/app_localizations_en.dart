// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Kaka';

  @override
  String get tagline => 'Your offline, open-source money buddy.';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get start => 'Start';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get obLanguageTitle => 'Choose your language';

  @override
  String get obRegionTitle => 'Calendar and digits';

  @override
  String get calendar => 'Calendar';

  @override
  String get calendarJalali => 'Solar Hijri (Jalali)';

  @override
  String get calendarGregorian => 'Gregorian';

  @override
  String get digits => 'Digits';

  @override
  String get digitsPersian => 'Persian ۱۲۳';

  @override
  String get digitsLatin => 'Latin 123';

  @override
  String get preview => 'Preview';

  @override
  String get obCurrencyTitle => 'Base currency';

  @override
  String get tomanNote => 'Toman is only a display unit: Kaka stores everything in rial.';

  @override
  String get decimals => 'Decimals shown';

  @override
  String get obAccountTitle => 'Your first account';

  @override
  String get obAccountHint => 'A bank account, a card or your wallet. You can add more later.';

  @override
  String get offlineNote => 'Everything stays encrypted on this phone. No sign-up, no server.';

  @override
  String get accountName => 'Account name';

  @override
  String get accountNameDefault => 'Wallet';

  @override
  String get openingBalance => 'Opening balance';

  @override
  String get currency => 'Currency';

  @override
  String get accountType => 'Type';

  @override
  String get typeAsset => 'Money I have';

  @override
  String get typeLiability => 'Debt / credit card';

  @override
  String get navHome => 'Home';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navSettings => 'Settings';

  @override
  String get add => 'Add';

  @override
  String get netWorth => 'Net worth';

  @override
  String get otherCurrencies => 'Other currencies';

  @override
  String get thisMonth => 'This month';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get transfer => 'Transfer';

  @override
  String get recent => 'Recent';

  @override
  String get seeAll => 'See all';

  @override
  String get accounts => 'Accounts';

  @override
  String get noTransactions => 'No transactions yet. Tap + to add one.';

  @override
  String get newAccount => 'New account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore';

  @override
  String get archived => 'Archived';

  @override
  String get archiveHint => 'Accounts are archived, never deleted, so your history stays correct.';

  @override
  String get addTransaction => 'New transaction';

  @override
  String get amount => 'Amount';

  @override
  String get fromAccount => 'From';

  @override
  String get toAccount => 'To';

  @override
  String get account => 'Account';

  @override
  String get category => 'Category';

  @override
  String get date => 'Date';

  @override
  String get note => 'Note';

  @override
  String get voidTitle => 'Void this transaction?';

  @override
  String get voidBody => 'It stays in history, crossed out, and no longer affects balances.';

  @override
  String get voidAction => 'Void';

  @override
  String get voided => 'Voided';

  @override
  String get opening => 'Opening balance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get accent => 'Accent';

  @override
  String get accentMonochrome => 'Black & white';

  @override
  String get accentOrange => 'Orange';

  @override
  String get accentLime => 'Lime';

  @override
  String get accentBlue => 'Blue';

  @override
  String get language => 'Language';

  @override
  String get about => 'About';

  @override
  String get aboutBody => 'Free and open source (MIT). Offline-first, bring your own AI.';

  @override
  String get baseCurrencyLocked =>
      'Changing the base currency only changes how totals are shown; stored amounts are untouched.';

  @override
  String get errAmount => 'Enter a valid amount';

  @override
  String get errTooPrecise => 'Too many decimal places for this currency';

  @override
  String get errName => 'Name is required';

  @override
  String get errSameAccount => 'Pick two different accounts';

  @override
  String get errCrossCurrency => 'Transfers between currencies come in a later version';

  @override
  String get errNoAccount => 'Add an account first';

  @override
  String get errGeneric => 'Something went wrong';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catBills => 'Bills';

  @override
  String get catHealth => 'Health';

  @override
  String get catFun => 'Fun';

  @override
  String get catHome => 'Home';

  @override
  String get catOther => 'Other';

  @override
  String get catSalary => 'Salary';

  @override
  String get catGift => 'Gift';

  @override
  String get catBusiness => 'Business';

  @override
  String get saved => 'Saved';

  @override
  String get categories => 'Categories';

  @override
  String get addCategory => 'New category';

  @override
  String get renameCategory => 'Rename category';

  @override
  String get categoryName => 'Category name';

  @override
  String get noCategories => 'No categories yet';

  @override
  String get errCategoryExists => 'A category with this name already exists';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get today => 'Today';

  @override
  String get ok => 'OK';

  @override
  String get queueTitle => 'Questions';

  @override
  String get queueEmpty =>
      'Nothing to confirm.\nShare a bank SMS to Kaka (or paste it) and it shows up here as a draft.';

  @override
  String get pasteSms => 'Paste a bank SMS';

  @override
  String get pasteSmsHint => 'Paste the SMS text here';

  @override
  String get read => 'Read';

  @override
  String get ingestAdded => 'Added to questions — check and confirm it';

  @override
  String get ingestDuplicate => 'Already in Kaka';

  @override
  String get ingestUnreadable => 'Couldn\'t read this SMS. Add it manually or send us a masked sample.';

  @override
  String get discard => 'Discard';

  @override
  String get editAndConfirm => 'Review & save';

  @override
  String get searchHint => 'Search notes, accounts, amounts';

  @override
  String get filterAccount => 'Filter by account';

  @override
  String get allAccounts => 'All accounts';

  @override
  String get fromDate => 'From';

  @override
  String get toDate => 'To';

  @override
  String get clearFilters => 'Clear';

  @override
  String get noResults => 'No matching transactions';

  @override
  String get settingsData => 'Data';

  @override
  String get shareTip => 'Tip: in your SMS app, share a bank message to Kaka';

  @override
  String get security => 'Security & backup';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockHint => 'Fingerprint, face or your phone\'s PIN';

  @override
  String get appLockUnavailable => 'Set a screen lock on your phone first';

  @override
  String get lockReason => 'Unlock Kaka';

  @override
  String get lockedTitle => 'Kaka is locked';

  @override
  String get unlock => 'Unlock';

  @override
  String get backupExport => 'Export encrypted backup';

  @override
  String get backupExportHint => 'A .kaka file protected by your password';

  @override
  String get backupRestore => 'Restore from backup';

  @override
  String get backupWorking => 'Encrypting… this takes a few seconds';

  @override
  String get backupPasswordTitle => 'Backup password';

  @override
  String get backupPasswordHint => 'There is no way to recover this password. Keep it safe.';

  @override
  String get backupEnterPassword => 'Enter backup password';

  @override
  String get password => 'Password';

  @override
  String get passwordRepeat => 'Repeat password';

  @override
  String get passwordTooShort => 'At least 8 characters';

  @override
  String get passwordMismatch => 'Passwords don\'t match';

  @override
  String get backupWrongPassword => 'Wrong password';

  @override
  String get backupNotKaka => 'This is not a Kaka backup';

  @override
  String get backupCorrupt => 'The backup is damaged or from a newer version';

  @override
  String get restoreTitle => 'Replace all data?';

  @override
  String get restoreBody => 'Everything on this phone will be replaced by the backup.';

  @override
  String get restoreAction => 'Replace';

  @override
  String get restoreDone => 'Backup restored';

  @override
  String queueBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions waiting for your confirmation',
      one: '1 transaction waiting for your confirmation',
    );
    return '$_temp0';
  }

  @override
  String get smsSection => 'Bank SMS';

  @override
  String get smsAutoRead => 'Read bank SMS automatically';

  @override
  String get smsAutoReadHint =>
      'Off by default. Kaka reads only the senders you pick, on this phone, and turns them into drafts for you to confirm.';

  @override
  String get smsPermissionDenied => 'SMS permission was not granted';

  @override
  String get smsSetupTitle => 'Bank senders & accounts';

  @override
  String get smsSetupHint =>
      'Turn on the senders that are your banks and pick which Kaka account each one (or each account number) belongs to. Other senders are never read.';

  @override
  String get smsShowAllSenders => 'Show all senders';

  @override
  String get smsNoSenders => 'No bank-like senders found in the last 6 months';

  @override
  String get smsDefaultAccount => 'Default account';

  @override
  String get smsAskEachTime => 'Ask me each time';

  @override
  String get smsUseDefault => 'Use the default';

  @override
  String get smsScanNow => 'Scan last 30 days';

  @override
  String get smsNoAccount => 'Account not linked';

  @override
  String smsScanResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new drafts in Questions',
      one: '1 new draft in Questions',
      zero: 'No new transactions',
    );
    return '$_temp0';
  }

  @override
  String smsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count messages', one: '1 message');
    return '$_temp0';
  }

  @override
  String smsAccountNumber(String number) {
    return 'Account $number';
  }

  @override
  String confidence(int percent) {
    return '$percent% sure';
  }

  @override
  String balanceMismatch(String bank, String kaka) {
    return 'Bank balance $bank, Kaka would show $kaka — a transaction may be missing';
  }

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get amountReceived => 'Amount received';

  @override
  String get exchangeHint =>
      'Different currencies: recorded as an exchange through FX accounts. The original stays in history (voided) when you edit.';

  @override
  String get exchangeRates => 'Exchange rates';

  @override
  String get addRate => 'Add rate';

  @override
  String get noRates => 'No rates yet. Add one so balances in other currencies count toward your net worth.';

  @override
  String get delete => 'Delete';

  @override
  String get assets => 'Assets';

  @override
  String get buySell => 'Buy / sell';

  @override
  String get buy => 'Buy';

  @override
  String get sell => 'Sell';

  @override
  String get assetsValue => 'Total value';

  @override
  String get holdings => 'Holdings';

  @override
  String get noHoldings => 'Nothing yet — tap Buy / sell.';

  @override
  String get unitPrices => 'Unit prices';

  @override
  String get noPrice => 'no price';

  @override
  String get setPrice => 'Set price';

  @override
  String get pricePerUnit => 'Price per unit';

  @override
  String get quantity => 'Quantity';

  @override
  String get totalOptional => 'Total paid / received (optional)';

  @override
  String get unitGram => 'g';

  @override
  String get unitCoin => 'pcs';

  @override
  String get monthlyReport => 'Monthly report';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get net => 'Net';

  @override
  String get reportSkipped => 'Some transactions are in a currency without a rate and are not included.';

  @override
  String get noRateFor => 'No exchange rate yet:';

  @override
  String get learnBank => 'Teach Kaka a new bank';

  @override
  String get learnBankHint => 'Paste 3–5 SMS from the same bank';

  @override
  String get learnHint =>
      'Paste 3 to 5 SMS of the same bank and layout (different amounts are best). Kaka compares them and builds a template — everything stays on this phone.';

  @override
  String get bankName => 'Bank name';

  @override
  String get customBank => 'My bank';

  @override
  String get learnDirection => 'If the SMS doesn\'t say debit/credit';

  @override
  String get learnDirectionAuto => 'Detect';

  @override
  String get learn => 'Learn';

  @override
  String get learnConfirm => 'Looks right — save';

  @override
  String get learnSaved => 'Saved. New SMS from this bank will be read with it.';

  @override
  String get learnedBanks => 'Learned banks';

  @override
  String get learnNeedThree => 'At least 3 samples';

  @override
  String get learnLayoutMismatch =>
      'These SMS don\'t share one layout. Use messages of the same type (e.g. only withdrawals).';

  @override
  String get learnNoAmount => 'Couldn\'t find an amount that changes between samples.';

  @override
  String get learnNoDirection => 'Couldn\'t tell debit from credit — choose it above.';

  @override
  String get learnFailed => 'The template didn\'t read every sample.';

  @override
  String get balance => 'Balance';

  @override
  String get aiSettings => 'AI assistant';

  @override
  String get aiSettingsHint => 'Your own key, Ollama, or none';

  @override
  String get aiHint =>
      'Kaka has no server and no built-in AI. Bring your own: any OpenAI-compatible API with your key, or Ollama on your computer. Off by default.';

  @override
  String get aiNone => 'None';

  @override
  String get aiBaseUrl => 'Base URL';

  @override
  String get aiBaseUrlHelper => 'Base URL (https://api.deepseek.com) or the full /chat/completions link — both work.';

  @override
  String get aiModel => 'Model';

  @override
  String get aiKey => 'API key';

  @override
  String get aiKeyHint => 'Stored only in this phone\'s secure storage, never in backups';

  @override
  String get aiKeySaved => 'A key is saved (leave empty to keep it)';

  @override
  String get aiKeyRemove => 'Remove saved key';

  @override
  String get aiPrivacy =>
      'Only what the assistant asks for via tools is sent, with card and account numbers masked. New transactions from chat only become drafts in Questions.';

  @override
  String get aiNotConfigured => 'Choose an AI provider first.';

  @override
  String get aiError => 'The AI request failed. Check the URL, model and key.';

  @override
  String get chat => 'Chat';

  @override
  String get chatHint => 'e.g. How much did I spend on food this month?';

  @override
  String get send => 'Send';

  @override
  String get secureScreen => 'Hide from screenshots';

  @override
  String get secureScreenHint => 'Blocks screenshots and hides Kaka in recent apps';

  @override
  String rateLabel(String currency) {
    return '1 $currency =';
  }

  @override
  String sampleN(int n) {
    return 'Sample $n';
  }

  @override
  String sampleNotRead(int n) {
    return 'Sample $n was not read';
  }

  @override
  String ratesAsOf(String date) {
    return 'Rates as of $date';
  }

  @override
  String ratesStale(String date) {
    return 'Rates are old ($date)';
  }

  @override
  String get payFrom => 'Paid from account';

  @override
  String get receiveInto => 'Received into account';

  @override
  String get noCashAccount => 'None (holdings only)';

  @override
  String get errTotalRequired => 'Enter the total to move money';

  @override
  String errSellMoreThanHeld(Object held) {
    return 'You hold only $held';
  }

  @override
  String get assetHistory => 'History';

  @override
  String get assetVoidBody => 'Void this entry? Linked money is returned too.';

  @override
  String get goldAndCoins => 'Gold & coins';

  @override
  String estimateFromPrice(Object amount) {
    return 'Estimate: $amount';
  }

  @override
  String get fromAi => 'Suggested by AI';

  @override
  String bgSmsBody(Object count) {
    return '$count new bank SMS to review';
  }

  @override
  String get smsBackgroundTitle => 'Also when Kaka is closed';

  @override
  String get smsBackgroundBody =>
      'Bank SMS from linked senders become drafts in the background, and you get a notification. Nothing is recorded until you confirm.';

  @override
  String get backupDueTitle => 'Time for a backup';

  @override
  String get backupDueBody => 'Kaka keeps everything only on this phone. Save an encrypted backup somewhere safe.';

  @override
  String get backupNow => 'Back up now';

  @override
  String get later => 'Later';

  @override
  String get backupReminder => 'Backup reminder';

  @override
  String get backupReminderOff => 'Off';

  @override
  String everyNDays(Object days) {
    return 'Every $days days';
  }

  @override
  String lastBackup(Object date) {
    return 'Last backup: $date';
  }

  @override
  String get neverBackedUp => 'No backup yet';

  @override
  String get changeIcon => 'Change icon';

  @override
  String get defaultIcon => 'Default icon';

  @override
  String get aiInsecureUrl => 'Not encrypted: use https:// for servers outside your home network.';

  @override
  String get addFirstTransaction => 'Add your first transaction';

  @override
  String get gettingStarted => 'Getting started';

  @override
  String get gsAccount => 'Add an account (wallet, bank, card)';

  @override
  String get gsTransaction => 'Record your first income or expense';

  @override
  String get gsSms => 'Let Kaka read your bank SMS (optional)';

  @override
  String get gsBackup => 'Save an encrypted backup';

  @override
  String get hide => 'Hide';

  @override
  String stepsDone(Object done, Object total) {
    return '$done of $total';
  }

  @override
  String get budgets => 'Budgets';

  @override
  String get addBudget => 'Add budget';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get noBudgets =>
      'Set a monthly limit for a category and Kaka shows how much is left — and warns when you are spending faster than the month is passing.';

  @override
  String get monthlyLimit => 'Monthly limit';

  @override
  String budgetSpentOf(Object spent, Object limit) {
    return '$spent of $limit';
  }

  @override
  String budgetLeft(Object amount) {
    return '$amount left';
  }

  @override
  String budgetAhead(Object amount) {
    return 'Spending ahead of the month · $amount left';
  }

  @override
  String budgetOver(Object amount) {
    return 'Over by $amount';
  }

  @override
  String get budgetCurrencyChanged => 'Base currency changed — edit this budget to set a new limit.';

  @override
  String get allCategoriesBudgeted => 'Every expense category already has a budget.';

  @override
  String get undo => 'Undo';

  @override
  String get importCsv => 'Import CSV / Excel';

  @override
  String get importCsvHint => 'Bank statement, spreadsheet or Kaka export';

  @override
  String get importHint =>
      'Pick a CSV or Excel (.xlsx) file. Kaka guesses the columns; check them, see the preview, then import. Rows already in the account are skipped, and you can undo the whole import.';

  @override
  String get importChooseFile => 'Choose file';

  @override
  String get importEmpty => 'This file has no data rows.';

  @override
  String get importNotUtf8 => 'Could not read the file as UTF-8. In Excel use Save As → \"CSV UTF-8\".';

  @override
  String get importNeedAccount => 'Add an account first.';

  @override
  String get importInto => 'Import into';

  @override
  String get importAmountsInToman => 'Amounts are in toman';

  @override
  String get importAmountsInTomanHint => 'Bank statements are usually in rial; Kaka exports are in rial.';

  @override
  String get importColumns => 'Columns';

  @override
  String get importNone => '—';

  @override
  String get importSignedAmount => 'Amount (negative = spent)';

  @override
  String get importDebit => 'Money out';

  @override
  String get importCredit => 'Money in';

  @override
  String get importMappingHint => 'Choose a date column and either an amount column or money out / money in.';

  @override
  String get importPreview => 'Preview';

  @override
  String importSummary(Object count, Object dupes) {
    return '$count new · $dupes already in the account';
  }

  @override
  String importBadLines(Object lines, Object count) {
    return 'Unreadable lines: $lines ($count total)';
  }

  @override
  String importSkippedKinds(Object count) {
    return '$count transfer/exchange/opening/voided rows skipped';
  }

  @override
  String get importFallbackCategory => 'Imported';

  @override
  String importMore(Object count) {
    return 'and $count more';
  }

  @override
  String get importNothingNew => 'Nothing new to import.';

  @override
  String importNow(Object count) {
    return 'Import $count';
  }

  @override
  String importDone(Object count) {
    return '$count transactions imported';
  }

  @override
  String get recurringTag => 'Repeats';

  @override
  String get recurring => 'Repeating';

  @override
  String get recurringHint => 'Rent, salary, subscriptions — due ones appear in the queue for a tap to confirm';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatNever => 'Never';

  @override
  String get repeatWeekly => 'Every week';

  @override
  String get repeatMonthly => 'Every month';

  @override
  String get noRecurring =>
      'Nothing repeats yet. When adding a transaction, choose \"Repeat\" — rent, salary, subscriptions — and Kaka will put it in the queue on its day.';

  @override
  String recurringNext(Object date) {
    return 'Next: $date';
  }

  @override
  String get recurringPaused => 'Paused';

  @override
  String get recurringDeleteConfirm => 'Stop repeating this? Transactions already recorded stay.';

  @override
  String get importBadXlsx => 'Could not read this Excel file. Try saving it as \"CSV UTF-8\".';

  @override
  String get comingUp => 'Coming up';

  @override
  String get settingsPlanning => 'Planning';

  @override
  String get settingsTools => 'Import & AI';

  @override
  String get repeatSaved => 'It will repeat; due ones appear in the queue.';

  @override
  String get acMetal => 'Precious metals';

  @override
  String get acCoin => 'Coins';

  @override
  String get acCrypto => 'Crypto';

  @override
  String get acStock => 'Stocks';

  @override
  String get acFund => 'Funds & ETFs';

  @override
  String get acBond => 'Bonds';

  @override
  String get acRealEstate => 'Real estate';

  @override
  String get acVehicle => 'Vehicles';

  @override
  String get acCollectible => 'Collectibles';

  @override
  String get acOther => 'Other';

  @override
  String get addAssetAction => 'Add';

  @override
  String get adjustAction => 'Correct quantity';

  @override
  String get asset => 'Asset';

  @override
  String get assetClass => 'Type';

  @override
  String get atCost => 'at cost';

  @override
  String get averageCost => 'Average cost';

  @override
  String get baseCurrency => 'Base currency';

  @override
  String get costAmount => 'Cost (total)';

  @override
  String get costBasis => 'Cost';

  @override
  String get costKnown => 'I know what it cost';

  @override
  String get costQuestion => 'What did it cost?';

  @override
  String get costTodayValue => 'Use today\'s value (from the last price)';

  @override
  String get costUnknown => 'Don\'t know';

  @override
  String get decimalsHint => '8 for most crypto, 3 for grams, 0 for shares or pieces.';

  @override
  String get decimalsLocked => 'Decimals can\'t change after creation.';

  @override
  String get editAsset => 'Edit asset';

  @override
  String get errBreaksLater => 'A later sale would then sell more than you held. Void that sale first.';

  @override
  String get errCurrencyMismatch => 'The account\'s currency must match';

  @override
  String get errNameRequired => 'Enter a name';

  @override
  String get errNoPriceForValue => 'No price yet: set one, or enter the cost';

  @override
  String get errOversell => 'You can\'t sell more than you hold on that date';

  @override
  String get errSamePlatform => 'Pick two different places';

  @override
  String get evAdjustIn => 'Found / correction +';

  @override
  String get evAdjustOut => 'Lost / correction −';

  @override
  String get evGiftIn => 'Gift or inheritance received';

  @override
  String get evGiftOut => 'Given as a gift';

  @override
  String get evIncome => 'Income (dividend, interest, staking)';

  @override
  String get evOpening => 'Already owned';

  @override
  String get evOpeningAction => 'Add something I already own';

  @override
  String get evSplit => 'Split / bonus shares';

  @override
  String get evTransferIn => 'Transfer in';

  @override
  String get evTransferOut => 'Transfer out';

  @override
  String get fairValueOptional => 'Value when received (optional)';

  @override
  String get feeIncludedBuy => 'Already included in the total: it becomes part of the cost.';

  @override
  String get feeIncludedSell => 'Already taken out of the amount received.';

  @override
  String get feeOptional => 'Fee (optional, for your records)';

  @override
  String get feesPaid => 'Fees paid';

  @override
  String get fifoHint => 'Off = weighted average (recommended). On = first bought, first sold.';

  @override
  String get fifoTitle => 'FIFO cost';

  @override
  String get hideAmounts => 'Hide amounts';

  @override
  String get showAmounts => 'Show amounts';

  @override
  String get incomeInKind => 'Received as units';

  @override
  String get incomeInKindHint =>
      'Staking, airdrop, reinvested dividend or dividend paid in shares; the value you enter becomes their cost';

  @override
  String get investmentIncome => 'Investment income';

  @override
  String get lastPrice => 'Last price';

  @override
  String get longPressToVoid => 'Long-press an entry to void it.';

  @override
  String get marketValue => 'Value now';

  @override
  String get nameEn => 'Name (English)';

  @override
  String get nameFa => 'Name (Persian)';

  @override
  String get newAsset => 'New asset';

  @override
  String get noHoldingsYet => 'Nothing here yet. Add what you already own, or record a buy.';

  @override
  String get noPlatform => 'Not specified';

  @override
  String get noRate => 'no rate';

  @override
  String get old => 'old';

  @override
  String get optional => 'optional';

  @override
  String get orCustom => 'Details';

  @override
  String get partlyUnknown => 'partly unknown';

  @override
  String get pickAsset => 'Pick an asset';

  @override
  String get pickFromList => 'Start from a common one';

  @override
  String get pkApp => 'App';

  @override
  String get pkBank => 'Bank';

  @override
  String get pkBroker => 'Broker';

  @override
  String get pkExchange => 'Exchange';

  @override
  String get pkHome => 'At home / safe';

  @override
  String get pkOther => 'Other';

  @override
  String get pkPerson => 'Person';

  @override
  String get pkWallet => 'Wallet';

  @override
  String get platform => 'Where it\'s kept';

  @override
  String get priceCurrency => 'Usual price currency';

  @override
  String priceOld(Object date) {
    return 'price from $date';
  }

  @override
  String get pricesManualHint => 'Kaka never guesses prices. Enter the price you see; old prices are marked.';

  @override
  String pricesNeedUpdate(Object n) {
    return '$n prices missing or old';
  }

  @override
  String get realizedGain => 'Realized gain';

  @override
  String get splitNew => 'New';

  @override
  String get splitOld => 'Old';

  @override
  String get swapAction => 'Exchange one asset for another';

  @override
  String get swapGet => 'I received';

  @override
  String get swapGive => 'I gave';

  @override
  String get swapHint =>
      'Not an expense: the given asset counts as sold at the agreed value, and that value becomes the new asset\'s cost.';

  @override
  String get swapValue => 'Agreed value';

  @override
  String get swapValueHint => 'What the deal was worth in money';

  @override
  String get symbolOptional => 'Symbol / ticker (optional)';

  @override
  String get totalPaidInclFees => 'Total paid (fees included)';

  @override
  String get totalReceivedNet => 'Total received (after fees)';

  @override
  String get unitEn => 'Unit (English)';

  @override
  String get unitFa => 'Unit (Persian)';

  @override
  String get unrealizedGain => 'Unrealized gain';

  @override
  String upToDecimals(Object n) {
    return 'Up to $n decimals';
  }

  @override
  String qtyDecimals(Object n) {
    return 'Quantity decimals: $n';
  }

  @override
  String get tooOldTitle => 'This ledger is from a test version';

  @override
  String get includeIlliquid => 'Count property and vehicles in net worth';

  @override
  String get platforms => 'Where assets are kept';

  @override
  String get newPlatform => 'New place';

  @override
  String get platformsHint =>
      'Exchanges, brokers, wallets, apps, a safe at home — name them as you like. Assets without a place stay under Not specified.';

  @override
  String get edit => 'Edit';

  @override
  String get nothingHere => 'Nothing here';

  @override
  String get platformName => 'Name';

  @override
  String get errNothingToTransfer => 'Nothing of this asset in the place you picked';

  @override
  String get transferAction => 'Move between places';

  @override
  String get transferFrom => 'From';

  @override
  String get transferTo => 'To';

  @override
  String get quantitySent => 'Quantity sent';

  @override
  String get networkFeeQty => 'Network fee taken from it (optional)';

  @override
  String get networkFeeHint => 'Cost stays the same; only the quantity shrinks.';

  @override
  String get allocation => 'Allocation';

  @override
  String get byPlatform => 'By place';

  @override
  String get byType => 'By type';

  @override
  String get valueHistory => 'Value over time';

  @override
  String get priceSources => 'Price sources';

  @override
  String get priceSourcesHint =>
      'All online sources are off until you enable them. Kaka never invents prices; manual entry always works. Only the symbol is sent — never your holdings.';

  @override
  String priceSourcesEnabledCount(Object n) {
    return '$n enabled';
  }

  @override
  String get priceRefresh => 'Refresh prices';

  @override
  String get priceRefreshNoneEnabled => 'Enable a price source first';

  @override
  String priceRefreshResult(Object ok, Object fail) {
    return 'Updated $ok, failed $fail';
  }

  @override
  String get priceExport => 'Export';

  @override
  String get priceImport => 'Import';

  @override
  String get priceImportOk => 'Source imported';

  @override
  String get priceImportFail => 'Could not import';

  @override
  String get priceUserSource => 'imported';

  @override
  String get priceBind => 'Bind assets';

  @override
  String get priceBindHint =>
      'Tell this source which symbol to use for each of your assets. Suggestions appear when the catalog knows a mapping.';

  @override
  String get priceSourceSymbol => 'Symbol on this source';

  @override
  String get priceSuggested => 'Suggested';

  @override
  String get priceParserHelpTitle => 'How to write a price parser';

  @override
  String get priceUsePage => 'Use this page';

  @override
  String get pricePreviewTitle => 'Parsed price';

  @override
  String get priceFormula => 'Price formula';

  @override
  String get priceFormulaHelp =>
      'Derive this price from other prices: symbols of your assets, currency codes (latest rate in your base currency) and numbers, with * and / only. Nothing is guessed: if a part has no price, there is no price.';

  @override
  String priceFormulaSymbols(String list) {
    return 'Available: $list';
  }

  @override
  String formulaUnknown(String token) {
    return 'Unknown symbol: $token';
  }

  @override
  String formulaMissing(String token) {
    return 'No price or rate yet for $token';
  }

  @override
  String get formulaNeedsPrice => 'Use at least one asset or currency, not only numbers';

  @override
  String get formulaCycle => 'The formula refers back to itself';

  @override
  String get formulaDivZero => 'Division by zero';

  @override
  String get formulaNotPositive => 'Result is not a positive price';

  @override
  String get formulaSyntax => 'Use symbols and numbers joined by * or /';

  @override
  String get formulaRemove => 'Remove';

  @override
  String formulaDerivedCount(int n) {
    return '$n composite prices updated';
  }

  @override
  String get priceSourceNew => 'New price source';

  @override
  String get priceSourceEdit => 'Edit price source';

  @override
  String get priceSourceCopyHint => 'Built-in sources can\'t be changed; this saves your own copy.';

  @override
  String get priceSourceNameEn => 'Name (English)';

  @override
  String get priceSourceNameFa => 'Name (Persian)';

  @override
  String get priceSourceKind => 'Type';

  @override
  String get priceKindJson => 'JSON API';

  @override
  String get priceKindCsv => 'CSV file';

  @override
  String get priceKindHtml => 'Web page (opens only when you tap)';

  @override
  String priceSourceUrl(String sym) {
    return 'URL ($sym = symbol)';
  }

  @override
  String get priceSourceExtractJson => 'Price path (JSONPath)';

  @override
  String get priceSourceAsOf => 'Date path (optional)';

  @override
  String get priceSourceExtractCsv => 'Column name or col:N';

  @override
  String get priceSourceCss => 'CSS selector';

  @override
  String get priceSourceRegex => 'Regex with (?<price>…) (optional)';

  @override
  String get priceSourceAttr => 'Read attribute (optional)';

  @override
  String get priceSourceQuote => 'Price currency code';

  @override
  String get priceSourceClasses => 'Meant for';

  @override
  String get priceSourceNotes => 'Notes (optional)';

  @override
  String get priceSourceTestHint => 'Test once with a symbol. Only the symbol is sent; nothing is saved as a price.';

  @override
  String get priceSourceTest => 'Test';

  @override
  String get priceSourceTestNeedsSymbol => 'Enter a symbol to test';

  @override
  String get priceSourceTestFailed => 'Test failed';

  @override
  String priceSourceErr(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'name': 'Give it a name',
      'id': 'Invalid id',
      'url': 'URL is required',
      'url_scheme': 'URL must start with https:// or http://',
      'extract': 'Price path is required',
      'css_or_regex': 'Give a CSS selector or a regex',
      'regex': 'The regex is invalid',
      'regex_price_group': 'The regex needs a group named price: (?<price>…)',
      'quote': 'Currency code must be 3–5 capital letters, e.g. USD',
      'other': 'Check the fields',
    });
    return '$_temp0';
  }

  @override
  String get priceSourceAdd => 'New source';

  @override
  String get people => 'People (owed & owing)';

  @override
  String get peopleHint =>
      'Money others owe you and money you owe. Each person counts in your net worth; void any payment from its history.';

  @override
  String get debtTheyOwe => 'They owe me';

  @override
  String get debtIOwe => 'I owe';

  @override
  String get debtTheyOweShort => 'Owes me';

  @override
  String get debtIOweShort => 'I owe';

  @override
  String get debtNew => 'New';

  @override
  String get debtPerson => 'Person';

  @override
  String get debtSettled => 'Settled';

  @override
  String get debtGotBack => 'Got money back';

  @override
  String get debtPaidBack => 'Paid back';

  @override
  String get debtLendMore => 'Lent more';

  @override
  String get debtBorrowMore => 'Borrowed more';

  @override
  String get debtHistory => 'History';

  @override
  String get debtHistoryHint => 'Long-press a payment to void it';

  @override
  String get debtNoMoneyMoves => 'No money moves now (existing debt)';

  @override
  String get debtOverSettle => 'More than what is owed';

  @override
  String get debtCashRequired => 'Choose an account';

  @override
  String get debtPersonRequired => 'Enter a name';

  @override
  String peopleCount(int n) {
    return '$n people';
  }

  @override
  String feeFromProfile(String pct) {
    return 'Suggested from this place\'s fee profile ($pct%) — edit if different';
  }

  @override
  String get platformBuyFee => 'Default buy fee (optional)';

  @override
  String get platformSellFee => 'Default sell fee + tax (optional)';

  @override
  String get platformFeeHint => 'Percent of the trade total, e.g. 0.25. Only pre-fills the fee in buy/sell forms.';

  @override
  String get platformFeeInvalid => 'Fee must be a percent between 0 and 100 (up to 4 decimals)';

  @override
  String get catalogUpdates => 'Update the source list from GitHub';

  @override
  String get catalogUpdatesHint =>
      'Off by default. Only when you tap Check: downloads the shared list (no data about you is sent). New sources stay off; your own sources are never changed.';

  @override
  String catalogVersion(String v) {
    return 'List version: $v';
  }

  @override
  String get catalogCheck => 'Check for updates';

  @override
  String get catalogReset => 'Use the built-in list';

  @override
  String catalogUpToDate(String v) {
    return 'Already up to date ($v)';
  }

  @override
  String catalogUpdated(String v, int n) {
    return 'Updated to $v ($n sources)';
  }

  @override
  String get catalogInvalid => 'The downloaded list was invalid and was ignored';

  @override
  String get catalogCheckFailed => 'Could not check';

  @override
  String get draftPriceTitle => 'Price';

  @override
  String get draftReviewTrade => 'Review trade';

  @override
  String get draftSavePrice => 'Save price';

  @override
  String get draftPriceSaved => 'Price saved';

  @override
  String get draftAssetMissing => 'This asset no longer exists';

  @override
  String get annualReturn => 'Annualized return (XIRR)';

  @override
  String get annualReturnUnknown => 'Not enough data';

  @override
  String annualReturnSkipped(String count) {
    return '$count assets left out (no price or unknown cost)';
  }

  @override
  String get portfolioReport => 'Portfolio report';

  @override
  String get bought => 'Bought';

  @override
  String get sold => 'Sold';

  @override
  String get noPortfolioActivity => 'No asset activity this month.';

  @override
  String get exportEventsCsv => 'Export all asset events (CSV)';

  @override
  String get portfolioReportNote => 'Amounts in the base currency at the stored exchange rate on or before each date.';

  @override
  String eventCount(String count) {
    return '$count events';
  }

  @override
  String get tradeImport => 'Import trades (CSV)';

  @override
  String get tradeImportHint =>
      'A buy/sell file from a broker or exchange. Assets must already exist in Kaka; money is read in the chosen currency\'s display unit.';

  @override
  String get pickFile => 'Choose file';

  @override
  String get tradeFieldDate => 'Date';

  @override
  String get tradeFieldSide => 'Buy / sell';

  @override
  String get tradeFieldAsset => 'Asset or symbol';

  @override
  String get tradeFieldQuantity => 'Quantity';

  @override
  String get tradeFieldTotal => 'Total';

  @override
  String get tradeFieldPrice => 'Unit price';

  @override
  String get tradeFieldFee => 'Fee';

  @override
  String get tradeFieldCurrency => 'Currency';

  @override
  String get tradeFieldNote => 'Note';

  @override
  String tradeImportReady(String count) {
    return '$count trades ready';
  }

  @override
  String tradeImportDuplicates(String count) {
    return '$count already in Kaka (skipped)';
  }

  @override
  String tradeImportErrors(String count) {
    return '$count lines could not be read';
  }

  @override
  String tradeImportDo(String count) {
    return 'Import $count trades';
  }

  @override
  String tradeImportDone(String count) {
    return '$count trades imported';
  }

  @override
  String get notMapped => '—';

  @override
  String get duplicateTag => 'duplicate';

  @override
  String get todayRateFallback => 'Some amounts are older than every stored rate and use today\'s rate.';

  @override
  String get wbImport => 'Import from Excel';

  @override
  String get wbImportHint => 'Everything: accounts, transactions, assets, prices, rates, people';

  @override
  String get wbModeSimple => 'Simple';

  @override
  String get wbModeFull => 'Full';

  @override
  String get wbSimpleInfo =>
      'One \"Transactions\" tab: date, type (income / expense / transfer), amount, account, category, note, currency. Unknown accounts and categories are created.';

  @override
  String get wbFullInfo =>
      'One workbook, several tabs, any subset: Accounts, Categories, Transactions, Transfers, Platforms, Assets, People, Trades, Prices, FX rates. Tab and column names can be English or Persian; other tabs (like README) are ignored. Google Sheets → Download → .xlsx works.';

  @override
  String get wbTemplate => 'Download sample sheet';

  @override
  String get wbPick => 'Choose file (.xlsx / .csv)';

  @override
  String get wbNoTabs => 'No known tab found. Name tabs like the sample (e.g. Transactions / تراکنش‌ها).';

  @override
  String wbSheetCounts(int n, int dup) {
    return '$n to import · $dup duplicates skipped';
  }

  @override
  String wbErrors(int n) {
    return '$n rows have problems — fix them in the file or import the rest';
  }

  @override
  String wbRow(int row, String problem) {
    return 'Row $row: $problem';
  }

  @override
  String wbImportN(int n) {
    return 'Import $n items';
  }

  @override
  String wbDone(int n) {
    return 'Imported $n items';
  }

  @override
  String get wbNothing => 'Nothing new to import';

  @override
  String wbFailed(String msg) {
    return 'Import failed, nothing was saved: $msg';
  }

  @override
  String get wbExport => 'Export my data (Full layout)';

  @override
  String get wbSheet_accounts => 'Accounts';

  @override
  String get wbSheet_categories => 'Categories';

  @override
  String get wbSheet_transactions => 'Transactions';

  @override
  String get wbSheet_transfers => 'Transfers';

  @override
  String get wbSheet_platforms => 'Platforms';

  @override
  String get wbSheet_assets => 'Assets';

  @override
  String get wbSheet_people => 'People';

  @override
  String get wbSheet_trades => 'Trades';

  @override
  String get wbSheet_prices => 'Prices';

  @override
  String get wbSheet_rates => 'FX rates';

  @override
  String wbErrMissingColumn(String col) {
    return 'required column \"$col\" is missing';
  }

  @override
  String get wbErrDate => 'date not understood';

  @override
  String get wbErrAmount => 'amount must be a positive number';

  @override
  String get wbErrType => 'type must be income, expense or transfer';

  @override
  String wbErrUnknown(String name) {
    return '\"$name\" not found — add it in its tab or in Kaka first';
  }

  @override
  String get wbErrCurrency => 'currency not understood';

  @override
  String get wbErrCurrencyMismatch => 'currency differs from the account currency';

  @override
  String get wbErrSameAccount => 'from and to are the same account';

  @override
  String get wbErrQuantity => 'quantity must be a positive number';

  @override
  String get wbErrTotal => 'total amount is required';

  @override
  String get wbErrKind => 'kind not understood (buy, sell, opening, gift in, gift out, income, adjust in/out)';

  @override
  String get wbErrRate => 'rate must be a positive number (not for the base currency)';

  @override
  String get wbErrDirection => 'direction must be \"they owe me\" or \"I owe\"';

  @override
  String get wbErrRequired => 'a required cell is empty';

  @override
  String get wbErrOther => 'invalid value';
}
