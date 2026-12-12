# Importing data from Excel / Google Sheets — ورود اطلاعات از اکسل

Settings › Tools › **Import from Excel** (also Assets › + › Import from Excel).
تنظیمات › ابزارها › **ورود از اکسل** (یا دارایی‌ها › + › ورود از اکسل).

Sample files (also downloadable inside the app): [`kaka-import-simple.xlsx`](import-templates/kaka-import-simple.xlsx),
[`kaka-import-full.xlsx`](import-templates/kaka-import-full.xlsx).
فایل‌های نمونه داخل برنامه هم با دکمهٔ «دانلود فایل نمونه» قابل دریافت‌اند.

## Two modes — دو حالت

- **Simple / ساده** — one tab `Transactions` / `تراکنش‌ها` (or a CSV/TSV file).
  یک برگه تراکنش‌ها (یا فایل CSV).
- **Full / کامل** — one workbook with several tabs. Any subset of tabs works; the app reads them
  together and applies them in dependency order. Tab and column names may be English or Persian, in any
  case or spacing. Other tabs (README, notes) are ignored. Google Sheets › File › Download › .xlsx works.
  یک فایل با چند برگه؛ هر کدوم رو داشته باشی کافیه. اسم برگه و ستون فارسی یا انگلیسی. برگه‌های دیگه نادیده گرفته می‌شن.

Rules / قواعد:
- Row 1 is the header. Rows starting with `#` (hints) and empty rows are skipped.
  ردیف اول عنوان ستون‌هاست؛ ردیف‌هایی که با `#` شروع می‌شن رد می‌شن.
- Dates: `2026-10-04`, `1405/07/12` (Jalali), `04/10/2026`, or Excel date cells. تاریخ شمسی و میلادی هر دو.
- Numbers: Persian or English digits, thousands separators OK. ارقام فارسی و جداکننده هزارگان مشکلی نداره.
- Currency: `IRT`/`تومان`, `IRR`/`ریال`, or an ISO code (`USD`, `EUR`…). Empty = your base unit.
- Rows refer to each other by **name** (accounts, platforms, people) or **symbol** (assets).
  ارجاع با اسم حساب/پلتفرم و نماد دارایی.
- Unknown accounts in transactions are created automatically; categories too.
- Anything already in Kaka is a **duplicate** and is skipped. موارد تکراری رد می‌شن.
- Problems are listed per tab with the sheet row number; the rest can still be imported.
- Import is one batch: if anything fails nothing is saved; **Undo** reverts the whole batch, and every
  entry stays voidable on its own. ورود یکجاست و «برگردون» همه‌ش رو برمی‌گردونه.
- Prices are never invented: only the prices in your Prices tab are stored. قیمتی از خودش ساخته نمی‌شه.

## Tabs and columns — برگه‌ها و ستون‌ها (`*` = required / اجباری)

Applied in this order / ترتیب اعمال:

| Tab (en / fa) | Columns (en / fa) |
|---|---|
| **FX rates** · Rates · Exchange rates / نرخ ارز · نرخ‌ها | date* تاریخ, currency* ارز, rate* نرخ (1 unit = N of your base, e.g. USD 105000 toman) |
| **Accounts** / حساب‌ها | name* نام, type نوع (asset, liability, loan, credit card…), currency ارز, opening balance موجودی اولیه |
| **Categories** / دسته‌ها | name* نام, type* نوع (income/expense · درآمد/هزینه) |
| **Platforms** / پلتفرم‌ها | name* نام, kind نوع, buy fee % کارمزد خرید ٪, sell fee % کارمزد فروش ٪ |
| **Assets** · Instruments / دارایی‌ها | symbol* نماد, name (en) نام انگلیسی, name (fa) نام فارسی, class گروه (coin, gold, crypto, stock, fund, currency…), unit واحد, decimals رقم اعشار, quote currency ارز قیمت |
| **People** / اشخاص · طلب و بدهی | name* نام, direction* جهت (they owe me / I owe · طلب دارم / بدهکارم), amount* مبلغ, currency ارز, date تاریخ, note توضیح |
| **Transactions** / تراکنش‌ها | date* تاریخ, type* نوع (income/expense/transfer · درآمد/هزینه/انتقال), amount* مبلغ, account* حساب, category دسته, to account به حساب (transfers), currency ارز, note توضیح |
| **Transfers** / انتقال‌ها | date* تاریخ, from account* از حساب, to account* به حساب, amount* مبلغ, currency ارز, note توضیح |
| **Trades** · Asset events / معاملات · رویدادهای دارایی | date* تاریخ, kind* نوع (buy, sell, opening, gift in, gift out, income/dividend, adjust in, adjust out), asset* دارایی (symbol), quantity مقدار, total مبلغ کل, fee کارمزد, cost بها (opening/gift: known cost; empty = unknown), platform پلتفرم, cash account حساب پول, currency ارز, note توضیح |
| **Prices** / قیمت‌ها | date* تاریخ, asset* دارایی, price* قیمت (per unit), currency ارز |
