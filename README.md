<div align="center">

# Catalyst — Android app

**Money meets _mood_.** Track every taka against how the day actually felt.

[![Download APK](https://img.shields.io/badge/Download-Catalyst%201.9.1-D4381C?style=for-the-badge&logo=android&logoColor=white)](https://github.com/HAVIC-47/catalyst-app/releases/download/v1.9.1/catalyst_1.9.1.apk)
&nbsp;
[![Latest release](https://img.shields.io/github/v/release/HAVIC-47/catalyst-app?style=for-the-badge&color=11101F&label=version)](https://github.com/HAVIC-47/catalyst-app/releases/latest)

**Direct download (1.9.1):** https://github.com/HAVIC-47/catalyst-app/releases/download/v1.9.1/catalyst_1.9.1.apk · every version: [releases](https://github.com/HAVIC-47/catalyst-app/releases)

Android 7.0+ · Flutter · same account and data as the [Catalyst web app](https://catalyst-hishab.vercel.app)

</div>

<p align="center">
  <img src="docs/screenshots/calendar.png" width="200" alt="Calendar — month view with mood faces and spend / income tints" />
  <img src="docs/screenshots/dashboard.png" width="200" alt="Dashboard — monthly summary and mood × money trend" />
  <img src="docs/screenshots/year.png" width="200" alt="Calendar — year heatmap" />
</p>
<p align="center">
  <img src="docs/screenshots/todo.png" width="200" alt="To-do board — columns of numbered tickets" />
  <img src="docs/screenshots/to-buy.png" width="200" alt="To buy list — items with prices and column totals" />
  <img src="docs/screenshots/memo-scan.png" width="200" alt="Memo scanner — items read from a receipt, ready to add" />
</p>
<p align="center">
  <img src="docs/screenshots/ai-summary.png" width="200" alt="AI money summary with suggestions on the ledger" />
  <img src="docs/screenshots/mood-entry.png" width="200" alt="Logging a mood with context tags" />
  <img src="docs/screenshots/calendar-light.png" width="200" alt="Calendar in light mode" />
</p>
<p align="center">
  <img src="docs/screenshots/notes-scan.png" width="200" alt="Notes screenshot read into expense and income entries" />
  <img src="docs/screenshots/list-scan.png" width="200" alt="A to-do list screenshot added straight onto the board" />
  <img src="docs/screenshots/ledger-edit.png" width="200" alt="Editing a transaction from the ledger" />
</p>
<p align="center">
  <img src="docs/screenshots/wallets.png" width="200" alt="Wallets — Cash, bKash, Nagad and Bank balances" />
  <img src="docs/screenshots/dhar.png" width="200" alt="Dhar / baki — who owes you and whom you owe" />
  <img src="docs/screenshots/bangla.png" width="200" alt="The calendar with the app in Bangla" />
</p>
<p align="center">
  <img src="docs/screenshots/devices.png" width="200" alt="Signed-in devices — remove any one of them, or sign out of all of them" />
  <img src="docs/screenshots/add-prices.png" width="200" alt="Bought items with no price yet, in one list to fill in" />
  <img src="docs/screenshots/bought-ask.png" width="200" alt="Moving a bought item back asks before taking its expense off" />
</p>

## Install

1. On your phone, open the **[direct download link](https://github.com/HAVIC-47/catalyst-app/releases/download/v1.9.1/catalyst_1.9.1.apk)**
   (or download it on a computer and send it over USB, Drive, Telegram…).
2. Open the downloaded `catalyst_1.9.1.apk` (the file is named after its version). Android asks once to allow
   installs from your browser or file manager — allow it, then tap **Install**.
3. Log in with your Catalyst account, or create one.

The download is a universal APK (~58 MB) that runs on any Android phone. A smaller build for
modern 64-bit phones, [`catalyst_1.9.1_arm64.apk`](https://github.com/HAVIC-47/catalyst-app/releases/download/v1.9.1/catalyst_1.9.1_arm64.apk) (~22 MB), is attached to every
[release](https://github.com/HAVIC-47/catalyst-app/releases).

**Updating:** install the newer APK over the old one — your data lives in the cloud, nothing is lost.
From 1.4.0 the app tells you when a new version is out: tap **Update** and the new APK downloads.

**New in 1.9.1:** **Last 30 days** — a new period next to Week, Month and Year: on the dashboard (every chart and the
mood × money trend), in the Transactions period filter, and in every AI summary.

**1.9.0:** a **Mood log** (More → Mood log) lists every mood you've logged, day by day — change one or
delete it. **Tap a calendar day** and the Money tab has **Scan memo** and **Upload photo**: what it reads lands on that
day. The last tile under **Category** adds a new category without leaving the entry. **Dhar counts in your day:**
money in is the day's income, money out its expenses — and any dhar can be changed or deleted right from
Transactions. **Vault Mode** is explained in plain words, with an example.

**1.8.0:** **edit any dhar** — the pen on it changes who, how much, the date, the wallet or the note. **Dhar shows in your transactions:** borrowing is money in and paying it back money out; lending is money out and
getting it back money in (it moves your wallet, never your income or spending). And **a calendar day** now has five
tabs: Money, Mood, Saving, **Dhar** (add one on that day) and **Transactions** (everything on that day).

**1.7.1:** **Update goes straight to the download** — tapping it never lands on a release page to scroll
through. And the app only tells you about a new version once its APK is up.

**1.7.0:** **bought goes to expenses** — mark something on a to-buy list as bought and it joins that day's
expenses, at its price; with no price yet it's logged anyway, and a notification asks you to add it. Moving it back
asks before taking the expense off. And **signed-in devices** in Settings → Account: see everywhere you're signed in,
remove any one device, or sign out of all of them. A plain **Sign out** only ever signs out the phone you're on.

**1.6.1:** the **update pop-up comes straight away** — the app looks for a new version every time it
opens (and every half hour while open), through github.com rather than GitHub's API, whose hourly limit phones on a
shared mobile-data address can run out of.

**1.6.0:** a **brighter light mode** — livelier colors that pop, with text that stays easy to read;
**icons for categories** instead of letters (picked from the name, or choose one); **your order** — drag the
dashboard sections and your categories up or down (or use the arrows); **scans know how you paid** — a bKash,
Nagad, card or bank screenshot, or a cash memo, picks its wallet by itself; **live gold and silver prices** for
zakat, with your gold's purity (24K, 22K, 21K, 18K); **Erase my data** in Settings → Account (every entry goes,
the account stays); **Remember me** on the login screen; and an **eye** to see the password you type. The APK is
now named after its version: `catalyst_1.6.0.apk`.

**1.5.0:** **recurring income and expenses** — salary on the 1st, rent, subscriptions: pick the day
(weekly, every 2 weeks, twice a month, monthly, every 3 months, yearly) and the time, and each one is added to your
ledger by itself, with a notification; **mood-spend alerts** when a low day comes with a lot more spending than
usual; **streaks and challenges** (no-spend days, spending under an amount, skipping a category, saving, logging
every day) with notifications; a **zakat calculator**; **net worth over time** on the dashboard; and
**Settings → Notifications**, where you turn off any kind of notification you don't want.

**1.4.3:** a new version **pops up** with an **Update** button that starts the download; **change your
password** in Settings → Account; and **categories** have an Expense and an Income page, with the box for a new one
on top and new categories coming first everywhere.

**1.4.2:** **Continue with Google** on the login screen; **Settings** is a short list now, each part
(language and currency, reminders, dashboard, categories, bKash & Nagad, About the app, account) on its own page;
and **four new home-screen widgets** — this month, wallets, bills due, and a mood check-in you tap to log.

**1.4.1:** bKash / Nagad messages come in by **Share** — press and hold one in your Messages app, tap
Share, then Catalyst (or copy it and paste it in Settings). The app no longer asks to read SMS, so Android's
Play Protect doesn't block installing it any more.

**1.4.0:** **Wallets** (Cash, bKash, Nagad, Bank — what's in each, and transfers between them),
**Dhar / baki** (money lent and borrowed, part payments, settle), **bills that log themselves** (tick one when
you pay it and the expense is added, then it moves to next month — with Undo), **reminders** on your phone
(evening check-in, bills and dhar due tomorrow, budgets at 80% / 100%), works **offline** (everything is kept
on the phone; entries and moods made offline sync later), a **home-screen widget** (today's spending and a
quick +), **bKash / Nagad** message suggestions (read on the phone only), an **AI monthly recap**,
**currency** choice, the whole app in **বাংলা**, and **Forgot password**, Google sign-in and **Delete account**.
Also a **new logo**, **About the app** in Settings, and a **What's new** pop-up after each update.

**1.3.0:** the **+** reads screenshots too. Choose a screenshot of your notes (Notepad, any notes
app) with expenses and income and they're added to your ledger — categories the note names that you don't
have yet are created for you, and you're told which. On **To-do** and **To buy**, **+** adds a whole list
from a screenshot straight onto the board (with Undo), and both boards get an **AI summary**. And every
transaction in the **Ledger** now has a pen: edit anything about it, and every total updates.

**1.2.1:** board columns move too — press and hold a column's title, then drag it left or right.

**1.2.0:** **To-do** and **To buy** boards — Jira-style columns you drag tickets across (press and
hold a ticket); **AI summaries and suggestions** for your money, savings, goals, bills, journal and mood, by
week, month or year; and a new bottom bar — Calendar · Dashboard · **+** · Ledger · More, where **+** opens
the memo scanner and Journal now lives in More. Install it over the older version — you stay logged in.
[Release notes](https://github.com/HAVIC-47/catalyst-app/releases/latest)

## One account, two apps

The app talks to the **same Supabase backend** as the [web app](https://github.com/HAVIC-47/catalyst)
([live](https://catalyst-hishab.vercel.app)). Log in with the same email and you see the same
transactions, moods, budgets, goals, bills, recurring entries, challenges, wallets, dhar, journal and boards — and
the same settings (language, currency, notifications, dashboard sections and their order, the zakat figures). Anything added on one shows up on the other —
pull down to refresh, or just reopen the app.

## Features

- **Calendar** — week, month and year views. Every day is tinted by its mood and by heavier spend or
  income, with a mood face and the day's amounts. The month view always fits one screen; the year view
  is a 12-month heatmap. Tap any day to log money or mood.
- **Dashboard** — this month's spent / earned / saved / average mood, a mood × money trend (net cash
  flow bars against the mood line, with correlation), and charts for spending and income by category,
  mood distribution, savings, mood tags and category frequency, plus **net worth over time** (what's in your
  wallets plus dhar owed to you, minus dhar you owe, at the end of each month) and your streak with the challenges
  going. Choose which sections to show, and drag them into the order you want, in Settings — shared with the web app.
- **Ledger** — every transaction grouped by day, with search (note, category, place, amount, even
  "october" or "monday") and filters by type, period or date range, category and amount. Tap the pen on
  any transaction to change its type, amount, category, date, time, place or note (or delete it) — every
  total in the app follows straight away.
- **Memo scanner** — tap **+** in the middle of the bottom bar and take a photo of a memo/receipt, or choose
  a photo or a screenshot of your notes (Notepad, any notes app) with expenses and income. Check what it found,
  then save: a memo's items — plus VAT or service charge — each become an expense, with any discount shared
  out; a note's lines become expenses and income, and categories it names that you don't have yet are created
  for you. The wallet comes from the image too: a bKash, Nagad, card or bank screenshot, or a cash memo, picks it by
  itself (change it if you like). Reads Bengali and English, printed or handwritten.
- **To-do and To buy** — Jira-style boards in More: status columns (To do → In progress → Done; To buy →
  In cart → Bought), numbered tickets with priority, due date, notes and — on to-buy lists — a price. Press and
  hold a ticket to drag it within or across columns, or a column's title to move the column left or right (the
  board scrolls when you reach an edge); tap a ticket to edit it. On a board, **+** adds a whole list from a
  screenshot of your notes — every item goes straight onto the board (ticked ones as done or bought), with Undo.
- **AI summaries and suggestions** — a weekly, monthly or yearly read of your ledger, savings, goals, bills,
  journal, mood and to-do and to-buy boards, with suggestions to manage money, save more, feel better or get
  through the list — on each of those screens and the dashboard. Written by Gemini on the web app's server and saved, so the web and the app show the same one.
- **Quick entry** — expense and income in one go, five moods with context tags (work, family, travel…),
  and savings; each with a time, place and note.
- **Budgets** — monthly limits per category that fill up as you spend and turn red when you go over, with
  alerts at 80% and 100%.
- **Goals** — savings targets with progress bars and quick additions.
- **Bills** — due dates, recurrence, overdue / due-soon warnings. Tick a bill when you pay it: the expense goes
  into the ledger (its category, from its wallet) and a repeating bill moves to its next due date — Undo takes
  both back.
- **Recurring income and expenses** — salary on the 1st, rent, subscriptions (More → Recurring). Set the name,
  income or expense, amount, category, wallet and how often — every week or two, twice a month on two days, every
  month on a day, every 3 months or every year — at a time of day, from a start date (an earlier start fills in
  the dates since) to an optional end. Each date is added to the ledger by itself: by the app or the web when open,
  or by the web's hourly job when neither is — never twice — and the phone notifies you at that time. Pause,
  edit or delete one any time; entries it already added stay.
- **Wallets** — where the money sits: Cash, bKash, Nagad and Bank to start (rename, add, archive). Each shows what's
  in it now; every entry picks its wallet; transfers move money between wallets without counting as spending, and
  a fee (a bKash cash-out) is logged as an expense.
- **Dhar / baki** — money you lent or borrowed, grouped by person: part payments, settle in full, write off, and
  the pen to change any of it. It shows in the ledger too: borrowing in, paying it back out; lending out, getting it back in.
- **Zakat calculator** — More → Zakat: your wallets and dhar come in by themselves; add cash elsewhere, gold (and
  its purity — 24K, 22K, 21K or 18K) and silver in bhori or grams, investments and debts due now. Gold and silver go
  at today's international prices (or type your own). It shows the nisab (silver or gold)
  and the 2.5% due, and **Log it as paid** adds it to the ledger. The figures are kept with your account.
- **Streaks and challenges** — More → Challenges: a streak for every day you log something (with the last 28 days
  at a glance), and challenges — no-spend days, spending under an amount, skipping a category, saving an amount or
  logging every day, for 3 to 30 days. Automatic entries don't count as spending. Mood & money shows what a low day
  costs next to a good one.
- **Mood-spend alerts** — a notification when a low-mood day comes with at least 1.5× your usual spending.
- **Bought goes to expenses** — on a to-buy list, an item reaching the last column (Bought) joins that day's
  expenses, under a category named like the list, else Shopping, from the default wallet. With no price it's logged
  at ৳0 and flagged: a notification (and another that evening), a banner and **Add price** in the ledger all lead to
  one sheet listing what still needs a price. Prices stay in step both ways. Moving the item back asks first:
  **Remove expense**, **Keep expense** (buying again logs a new one) or **Cancel** (it stays in Bought). One expense
  per item, whichever device gets there first. Ticked items from a scanned list land in Bought without logging
  anything — their date and price are unknown.
- **Notifications** — scheduled on the phone, so they work offline: an evening "how was today?" when no mood is
  logged, the day before a bill or dhar is due, budget alerts, each recurring entry, a streak about to end, a
  challenge's last day, bought items still without a price, and milestones and wins. Settings → Notifications turns each kind on or off (shared with
  the web), with the check-in time.
- **Offline** — the app keeps a copy of your data on the phone, so it opens on everything with no connection. Money
  entries and moods you add (or edit, or delete) offline — for any day, month or year — wait on the phone and sync
  in order once you're back online; a banner shows what's waiting.
- **Home-screen widgets** — five of them (press and hold the home screen → Widgets → Catalyst): **Spent today**
  with a **+** for a new entry, **This month** (spent, earned, saved), **Wallets** (each balance and the total),
  **Bills due** (the next three, overdue ones in red) and a **Mood check-in** — tap a face and the app opens on a
  mood entry with it picked. They follow the app's language and currency, and tapping one opens its page.
- **bKash / Nagad messages** — share a confirmation message to Catalyst (press and hold it in your Messages app →
  Share → Catalyst) or paste it in Settings, and the app suggests the entry (payments, send money, received,
  recharge, bills) or transfer (cash in / out, add money, to bank). Nothing is saved until you review and add; the
  message is read on the phone and never leaves it. No SMS permission is needed.
- **AI monthly recap** — on the dashboard: the month (or year) in one read, with what to do differently next time.
- **Journal** — a daily log with a mood, plus custom habits to tick off each day.
- **Vault Mode** — count all income and spending against your savings pool.
- **Currency** — taka by default; Settings switches how amounts are written (dollar, Canadian dollar, euro, rupee…).
- **বাংলা** — the whole app in Bangla, with Bengali dates and digits (Settings → Language, or on the login screen).
- **Account** — **Remember me** on the login screen (off: the app asks you to log in again once it's been closed or
  away for a few minutes), an eye to see the password you type, change password (Settings → Account: the current
  one, then the new one), forgot password (the email's link opens the app to set a new one), optional Google
  sign-in, **signed-in devices** (Settings → Account: every login with its device's name and when it was last active
  — **Remove** signs out any one of them, within a couple of minutes on a device that's open, and **Sign out of all
  devices** does them all), **Erase my data** (every entry, wallet, bill, board and note goes; the account and
  settings stay — for starting fresh) and Delete account.
- **Updates** — the app looks for a new version every time it opens (and every half hour while open); when one is
  on GitHub it pops up (once per version, again a few days after **Later**) and shows a banner; **Update** starts
  the download. The first launch after an update pops up what's new.
- **About the app** — everything the app does, with what's new in this version on top, plus the version and
  **Check for updates**.
- **Settings** — a short list that says how each thing is set (language and currency, notifications, dashboard,
  categories, bKash & Nagad, About the app, account); each opens its own page. Categories has an Expense and an
  Income page: give each category an icon and a color, and drag them into your order — the entry screen lists them
  the same way.
- **Dark and light themes** — dark by default; the light theme is bright and lively. The same design as the web.

## Build from source

Requirements: [Flutter](https://docs.flutter.dev/get-started/install) 3.47+, JDK 17 and the Android SDK.

```powershell
git clone https://github.com/HAVIC-47/catalyst-app.git
cd catalyst-app
copy env.example.json env.json     # then fill in your Supabase URL + anon key
.\build_apk.bat                    # -> dist\catalyst_<version>.apk
```

`build_apk.ps1` options: `-Small` builds the 64-bit-only APK, `-Install` installs it on a phone
connected over USB (with USB debugging on). Release builds are obfuscated; keep `build\symbols` if
you want to read crash stack traces later.

To run on a connected phone or emulator while developing:

```powershell
flutter run --dart-define-from-file=env.json
```

### Configuration

`env.json` (git-ignored) holds the Supabase project the app connects to — the same values as the web
app's `NEXT_PUBLIC_SUPABASE_URL` / `NEXT_PUBLIC_SUPABASE_ANON_KEY`:

```json
{ "SUPABASE_URL": "https://YOUR-PROJECT.supabase.co", "SUPABASE_ANON_KEY": "your-anon-key", "GOOGLE_SIGN_IN": "off" }
```

Set `"GOOGLE_SIGN_IN": "on"` once the Google provider is set up in Supabase. Password-reset and Google sign-in
come back into the app through `com.havic47.catalyst://login-callback` — add it to Supabase → Authentication →
URL Configuration → Redirect URLs (see the web repo's README).

The memo scanner sends photos to the web app's `/api/scan-memo`, the list scanner to its `/api/scan-list`,
and the AI summaries call its `/api/ai-insights` (set `API_BASE_URL` to point them elsewhere; it defaults to
the live site), with the user's login token. The Gemini key lives only on that server — it is never in this repo or the APK.

The anon key is public by design; every table is protected by row-level security, so each account
only ever sees its own rows. The database schema and its hardening live in the web repo
(`db/supabase.sql`, `db/security.sql`).

### Permissions

`POST_NOTIFICATIONS` (asked once, for reminders) and `RECEIVE_BOOT_COMPLETED` (puts scheduled reminders back after
a restart). No SMS permission: Play Protect blocks sideloaded apps that ask for one (1.4.0 did, for reading
bKash / Nagad messages), so from 1.4.1 a message reaches the app only when the user shares or pastes it — the
`SEND` / `text/plain` share target on `MainActivity`.

### Releasing

Bump `version:` in `pubspec.yaml`, add what the release brings to `releases()` in `lib/data/features.dart`
(the What's new pop-up and the top of About — a test fails until the new version has its notes), and tag the
GitHub release `v` + that version (e.g. `v1.6.0`), with `catalyst_<version>.apk` and `catalyst_<version>_arm64.apk`
attached (upload the universal one first: versions before 1.6 take the first APK they find). The in-app update
banner compares the installed version with the latest release and downloads its universal APK. Both files carry
the same version code, 2000 + the build number (the per-ABI arm64 build adds 2000; `build_apk.ps1` gives the
universal build the same), so a phone can update from either file to either file.

### Google Play

`build_aab.ps1` (or double-click `build_aab.bat`) builds the signed App Bundle Google Play takes —
`dist\catalyst_<version>.aab`, with the same version code as the APKs (2000 + the build number) and R8's
`mapping.txt` beside it. It needs `env.json` and `android/key.properties`: the release keystore is the upload key.
The Play build is compiled with `STORE=play` (`lib/config.dart`): Google Play updates it, so it never asks GitHub
for releases or offers an APK download (Play doesn't allow an app to update itself another way) — no update pop-up,
banner or "App updates" setting, and About the app opens the Play page instead. Everything else is the same app.
The login screen and About the app link to the website's Privacy Policy and Terms; the account-deletion page Play
asks for is the website's `/delete-account`.

### Logo

The launcher icon has a light and a dark version: `mipmap-*` (white mark on red-orange, `values/colors.xml`) and
`mipmap-night-*` (terracotta mark on near-black, `values-night/colors.xml`). Launchers that follow the system's dark
mode switch between them; others keep the one shown when the app was installed or updated. Inside the app the logo
follows the app's theme (`assets/brand/`).

### Signing

Release builds are signed with the keystore named in `android/key.properties`. Both files are
git-ignored — without them the build falls back to the debug key, which installs fine but can't
update an app that was signed with the release key.

## Project structure

```
lib/
  main.dart            app entry, auth gate, themes
  config.dart          Supabase settings (from env.json at build time)
  models.dart          domain types — mirror the web's src/types
  data/repo.dart       Supabase queries — mirror the web's src/lib/db
  data/app_state.dart  central store — mirrors the web's useAppData
  data/secure_session_storage.dart  login session in Keystore-encrypted storage
  data/insights.dart   AI summaries client (the web's /api/ai-insights)
  data/offline.dart    offline copy of the data + the outbox for entries made offline
  data/money_db.dart   the database calls behind bills, wallets, transfers, dhar, recurring entries and challenges
  data/account.dart    delete account (the web's /api/account/delete)
  data/devices.dart    signed-in devices (the functions in the web's db/supabase.sql)
  data/features.dart   what the app does (About the app) and what each release brought (What's new)
  services/            reminders (local notifications), update check, what's new, home-screen widget, bKash / Nagad messages
  screens/wallets_screen.dart, dhar_screen.dart, sms_review_sheet.dart
  screens/about_screen.dart  About the app and the what's-new pop-up
  util/money.dart      wallet balances, next due dates, what a bill is logged as — the web's lib/money.ts
  util/recurring.dart  when each recurring entry falls due — the web's lib/recurring.ts
  util/habits.dart     streaks, challenges and mood-spend alerts — the web's lib/habits.ts
  util/networth.dart, util/zakat.dart  net worth over time and the zakat sums — the web's lib/networth.ts, lib/zakat.ts
  screens/recurring_screen.dart, challenges_screen.dart, zakat_screen.dart
  util/i18n.dart       tr() and Bengali digits; util/bn.dart holds the Bangla text
  util/currency.dart   the account's currency
  data/scan.dart       photo picker + the web's photo readers (/api/scan-memo, /api/scan-list)
  screens/memo_sheet.dart  memo scanner: memo -> one expense per item; notes -> expenses, income, new categories
  screens/list_scan_sheet.dart  list scanner: screenshot of a list -> tickets on the board, with Undo
  screens/boards_screen.dart  To-do / To buy boards with drag and drop
  screens/price_sheet.dart  the expenses that still need a price, to fill in
  widgets/ai_insights.dart  the AI summary card
  widgets/scan_ui.dart  pieces shared by the two scanners
  util/limits.dart     text length limits (same as the database checks)
  theme/               design tokens (same values as the web's globals.css)
  widgets/             cards, buttons, segmented controls, charts, mood faces
  screens/             one screen per web page, plus the entry sheet and app shell
android/…/MainActivity.kt   the share target (bKash / Nagad messages) and widget channels
android/…/Widgets.kt        the five home-screen widgets (figures sent by services/widget_sync.dart)
build_apk.ps1          release build script (build_apk.bat to double-click)
```

## Tech

Flutter 3.47 · Dart 3.13 · [supabase_flutter](https://pub.dev/packages/supabase_flutter) ·
provider · [Lucide](https://lucide.dev) icons · charts drawn with `CustomPainter` ·
fonts: Newsreader, Hanken Grotesk and IBM Plex Mono (SIL Open Font License, bundled in `assets/fonts`).
