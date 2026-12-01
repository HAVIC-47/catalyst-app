// What the app does (Settings → About the app) and what each release brought (the
// pop-up after an update, and the top of About). Built when shown, so the text
// follows the language. These are the Android app's features — the web lists its own.
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config.dart';
import '../util/i18n.dart';

class Feature {
  const Feature(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;
}

class FeatureGroup {
  const FeatureGroup(this.title, this.accent, this.features);

  final String title; // "Money"
  final String accent; // "& entries" (italic)
  final List<Feature> features;
}

class Release {
  const Release(this.version, this.notes);

  final String version; // "1.4.0"
  final List<Feature> notes;
}

/// What each release brought, newest first — add one for every version shipped.
List<Release> releases() => [
      Release('1.9.1', [
        Feature(
          LucideIcons.calendarRange,
          tr('Last 30 days'),
          tr('A new period next to Week, Month and Year: on the dashboard, in the Transactions filter and in every AI summary.'),
        ),
      ]),
      Release('1.9.0', [
        Feature(LucideIcons.smile, tr('Mood log'), tr("Every mood you've logged, day by day. Change one or delete it, from More → Mood log.")),
        Feature(LucideIcons.camera, tr('Scan from a calendar day'), tr('Tap a day, then Scan memo or Upload photo: what it reads lands on that day.')),
        Feature(LucideIcons.plus, tr('Add a category as you go'), tr('The last tile under Category makes a new one without leaving the entry.')),
        Feature(
          LucideIcons.handCoins,
          tr('Dhar counts in your day'),
          tr("Money in from dhar counts with the day's income, money out with its expenses. Change or delete any dhar right from Transactions."),
        ),
        Feature(LucideIcons.vault, tr('Vault Mode, explained'), tr('Tap the info dot beside Vault Mode for a plain explanation with an example.')),
      ]),
      Release('1.8.0', [
        Feature(LucideIcons.pencil, tr('Edit dhar'), tr('Change who, how much, the date, the wallet or the note on any dhar, with the pen on it.')),
        Feature(
          LucideIcons.handCoins,
          tr('Dhar in your transactions'),
          tr('Borrowing shows as money in and paying it back as money out; lending is money out and getting it back is money in. It moves your wallet, not your income or spending.'),
        ),
        Feature(
          LucideIcons.calendarDays,
          tr('More in a calendar day'),
          tr("Tap a day for Money, Mood, Saving, Dhar, and that day's Transactions."),
        ),
      ]),
      Release('1.7.1', [
        Feature(
          LucideIcons.download,
          tr('Update starts the download'),
          tr("Tapping Update goes straight to the new version's download, with no release page to scroll through. And the app only tells you about a new version once it's ready to download."),
        ),
      ]),
      Release('1.7.0', [
        Feature(
          LucideIcons.shoppingCart,
          tr('Bought goes to expenses'),
          tr("Mark something on a to-buy list as bought and it joins that day's expenses, at its price — or with no price yet and a reminder to add it. Moving it back asks before taking the expense off."),
        ),
        Feature(
          LucideIcons.monitorSmartphone,
          tr('Signed-in devices'),
          tr('See everywhere your account is signed in, in Settings → Account. Remove any one device, or sign out of all of them.'),
        ),
      ]),
      Release('1.6.2', [
        if (playStore)
          Feature(LucideIcons.store, tr('On Google Play'), tr('Catalyst comes from Google Play now, and Google Play keeps it up to date.')),
        Feature(
          LucideIcons.shieldCheck,
          tr('Privacy Policy and Terms'),
          tr('The login screen and About the app link to the Privacy Policy and the Terms of Service.'),
        ),
      ]),
      Release('1.6.1', [
        Feature(
          LucideIcons.download,
          tr('Updates show up straight away'),
          tr('The app looks for a new version every time it opens, and finds it even when GitHub is busy — so the update pop-up comes as soon as one is out.'),
        ),
      ]),
      Release('1.6.0', [
        Feature(LucideIcons.palette, tr('A brighter light mode'), tr('Livelier colors in light mode — moods, charts and categories pop, and the text stays easy to read.')),
        Feature(
          LucideIcons.shapes,
          tr('Icons for categories'),
          tr('Every category shows an icon instead of a letter — picked from its name, or choose one in Settings → Categories.'),
        ),
        Feature(
          LucideIcons.gripVertical,
          tr('Your order'),
          tr('Drag the dashboard sections and your categories up or down (or use the arrows) — what matters most comes first.'),
        ),
        Feature(LucideIcons.wallet, tr('Scans know how you paid'), tr('A bKash, Nagad, card or bank screenshot — or a cash memo — picks its wallet by itself.')),
        Feature(LucideIcons.coins, tr('Live gold and silver prices'), tr("Zakat goes at today's international prices, counting your gold by its purity (24K, 22K, 21K, 18K).")),
        Feature(LucideIcons.eraser, tr('Erase my data'), tr('Settings → Account: delete every entry but keep the account, to start fresh.')),
        Feature(LucideIcons.eye, tr('Remember me, and see your password'), tr('Choose whether the app keeps you signed in, and tap the eye to see what you typed.')),
      ]),
      Release('1.5.0', [
        Feature(
          LucideIcons.repeat,
          tr('Recurring income and expenses'),
          tr('Salary on the 1st, rent, subscriptions: pick the day (weekly, twice a month, monthly…) and the time, and '
              "each one is added by itself — you're told when it is."),
        ),
        Feature(LucideIcons.smile, tr('Mood-spend alerts'), tr('A heads-up when a low day comes with a lot more spending than usual.')),
        Feature(
          LucideIcons.flame,
          tr('Streaks and challenges'),
          tr('A streak for every day you log something, and challenges like no-spend days or spending under an amount.'),
        ),
        Feature(LucideIcons.handHeart, tr('Zakat calculator'), tr('Your wallets and dhar come in by themselves; add gold and silver to see the nisab and the 2.5% due.')),
        Feature(LucideIcons.chartLine, tr('Net worth over time'), tr("Wallets plus what you're owed, minus what you owe — month by month on the dashboard.")),
        Feature(LucideIcons.bellRing, tr('Choose your notifications'), tr("Settings → Notifications: turn off any kind you don't want.")),
      ]),
      Release('1.4.3', [
        Feature(LucideIcons.download, tr('Updates pop up'), tr('When a new version is out, the app tells you right away — Update starts the download.')),
        Feature(LucideIcons.keyRound, tr('Change your password'), tr('Settings → Account: your current password, then the new one.')),
        Feature(
          LucideIcons.tags,
          tr('Categories, newest first'),
          tr('Expense and Income each have their own page, the box for a new one is at the top, and a new category comes '
              'first everywhere.'),
        ),
      ]),
      Release('1.4.2', [
        if (googleSignIn)
          Feature(LucideIcons.keyRound, tr('Continue with Google'), tr('Sign in with your Google account — no password to remember.')),
        Feature(
          LucideIcons.settings,
          tr('Settings, sorted'),
          tr('Settings is a short list now — language and currency, reminders, dashboard, categories, bKash & Nagad, '
              'account — each on its own page.'),
        ),
        Feature(
          LucideIcons.appWindow,
          tr('Four new widgets'),
          tr('This month, Wallets, Bills due and a Mood check-in. Press and hold your home screen, tap Widgets, then '
              'Catalyst.'),
        ),
      ]),
      Release('1.4.1', [
        Feature(
          LucideIcons.share2,
          tr('Share a bKash or Nagad message'),
          tr('Press and hold the message in your Messages app, tap Share, then Catalyst — or copy it and paste it in '
              'Settings. The entry is ready for you to check.'),
        ),
        Feature(
          LucideIcons.shieldCheck,
          tr('No SMS permission'),
          tr("The app doesn't ask to read your messages any more, so Android no longer blocks installing it."),
        ),
      ]),
      Release('1.4.0', [
        Feature(LucideIcons.wallet, tr('Wallets'), tr("Cash, bKash, Nagad and Bank: what's in each, and transfers between them.")),
        Feature(LucideIcons.handCoins, tr('Dhar / baki'), tr('Money you lent or borrowed, per person — part payments, settle, write off.')),
        Feature(
          LucideIcons.receipt,
          tr('Bills that log themselves'),
          tr('Tick a bill when you pay it: the expense is added and the bill moves to its next date. Undo takes both back.'),
        ),
        Feature(LucideIcons.bellRing, tr('Reminders'), tr('An evening check-in, bills and dhar due tomorrow, and budget alerts at 80% and 100%.')),
        Feature(LucideIcons.wifiOff, tr('Works offline'), tr("Everything stays on the phone; entries and moods made offline sync when you're back online.")),
        Feature(LucideIcons.appWindow, tr('Home-screen widget'), tr("Today's spending at a glance, and a + for a quick entry.")),
        Feature(LucideIcons.messageSquareText, tr('bKash / Nagad messages'), tr('Optional: entries suggested from payment messages, read on the phone only.')),
        Feature(LucideIcons.calendarCheck, tr('AI monthly recap'), tr('The month in one read on the dashboard, with what to do differently next time.')),
        Feature(LucideIcons.coins, tr('Currency'), tr('Taka by default — or dollar, Canadian dollar, euro, rupee and more.')),
        Feature(LucideIcons.languages, 'বাংলা', tr('The whole app in Bangla, with Bengali dates and digits.')),
        Feature(
          LucideIcons.keyRound,
          tr('Account'),
          googleSignIn ? tr('Forgot password, Google sign-in and Delete account.') : tr('Forgot password and Delete account.'),
        ),
        Feature(LucideIcons.download, tr('Updates'), tr("The app tells you when a new version is out — Update downloads it — and shows what's new.")),
        Feature(LucideIcons.sparkles, tr('A new look'), tr('A new logo, and Settings → About the app lists everything Catalyst does.')),
      ]),
    ];

/// Everything the app does, by theme.
List<FeatureGroup> appFeatures() {
  final site = Uri.tryParse(apiBaseUrl)?.host ?? apiBaseUrl;
  return [
    FeatureGroup(tr('Money'), tr('& entries'), [
      Feature(LucideIcons.plus, tr('Quick entry'), tr('Expense, income, savings or a mood in a few taps — each with a time, place and note.')),
      Feature(
        LucideIcons.receipt,
        tr('Ledger'),
        tr('Every entry by day, with search (even "october" or "monday") and filters. Tap the pen to change or delete one — '
            'every total follows.'),
      ),
      Feature(
        LucideIcons.scanLine,
        tr('Memo scanner'),
        tr('Photograph a memo or receipt, or pick a screenshot of your notes: its lines become entries for you to check, in the '
            'wallet it was paid from (bKash, Nagad, card, cash…). Reads Bengali and English, printed or handwritten.'),
      ),
      Feature(
        LucideIcons.wallet,
        tr('Wallets'),
        tr("Cash, bKash, Nagad and Bank to start. See what's in each; transfers move money between them without counting as spending."),
      ),
      Feature(
        LucideIcons.bell,
        tr('Bills'),
        tr('Due dates, repeats and overdue warnings. Tick a bill when you pay it: the expense is logged and the bill moves to its next date.'),
      ),
      Feature(LucideIcons.piggyBank, tr('Budgets'), tr('Monthly limits per category that fill up as you spend, with alerts at 80% and 100%.')),
      Feature(LucideIcons.target, tr('Goals'), tr('Savings targets with progress bars and quick additions.')),
      Feature(LucideIcons.handCoins, tr('Dhar / baki'), tr('Money you lent or borrowed, per person: part payments, settle in full or write off.')),
      Feature(
        LucideIcons.repeat,
        tr('Recurring income and expenses'),
        tr('Salary on the 1st, rent, subscriptions: set the day (once or twice a month, weekly…) and the time, and each one is added by itself — with a notification.'),
      ),
      Feature(LucideIcons.vault, tr('Vault Mode'), tr("Whatever you don't spend counts as savings: income goes in, expenses come out.")),
      Feature(LucideIcons.chartLine, tr('Net worth'), tr("Wallets plus what you're owed, minus what you owe — month by month on the dashboard.")),
      Feature(
        LucideIcons.handHeart,
        tr('Zakat calculator'),
        tr("Wallets and dhar come in by themselves; gold and silver go at today's international prices (or yours) — then the nisab and the 2.5% due."),
      ),
    ]),
    FeatureGroup(tr('Mood'), tr('& days'), [
      Feature(LucideIcons.smile, tr('Mood check-in'), tr('Five moods, with what the day was about — work, family, travel…')),
      Feature(
        LucideIcons.calendarDays,
        tr('Calendar'),
        tr('Week, month and year views. Every day is tinted by its mood and its money; tap one to log.'),
      ),
      Feature(LucideIcons.notebookPen, tr('Journal'), tr('A daily log with a mood, plus habits to tick off each day.')),
      Feature(
        LucideIcons.flame,
        tr('Streaks and challenges'),
        tr('A streak for every day you log something, and challenges like no-spend days or spending under an amount — with notifications.'),
      ),
      Feature(LucideIcons.smile, tr('Mood-spend alerts'), tr('A heads-up when a low day comes with a lot more spending than usual.')),
      Feature(
        LucideIcons.layoutGrid,
        tr('Dashboard'),
        tr('The month at a glance: spent, earned, saved, average mood, the mood × money trend and charts by category.'),
      ),
    ]),
    FeatureGroup(tr('Lists'), tr('& plans'), [
      Feature(
        LucideIcons.listTodo,
        tr('To-do and To buy'),
        tr('Boards with columns and numbered tickets — priority, due dates, notes and prices. Press and hold to drag.'),
      ),
      Feature(
        LucideIcons.shoppingCart,
        tr('Bought goes to expenses'),
        tr("Mark something on a to-buy list as bought and it joins that day's expenses, at its price — or with no price yet and a reminder to add it. Moving it back asks before taking the expense off."),
      ),
      Feature(
        LucideIcons.scanText,
        tr('Lists from a screenshot'),
        tr('On a board, + adds a whole list from a screenshot or photo — ticked items land as done, with Undo.'),
      ),
    ]),
    FeatureGroup(tr('AI'), tr('& insights'), [
      Feature(
        LucideIcons.sparkles,
        tr('AI summaries'),
        tr('A weekly, monthly or yearly read of your money, mood, journal, goals, bills and boards — with suggestions.'),
      ),
      Feature(LucideIcons.calendarCheck, tr('AI monthly recap'), tr('The month in one read on the dashboard, with what to do differently next time.')),
    ]),
    FeatureGroup(tr('On your'), tr('phone'), [
      Feature(
        LucideIcons.bellRing,
        tr('Reminders'),
        tr('An evening "how was today?", bills and dhar due tomorrow, recurring entries, streaks and challenges — scheduled on '
            'the phone, so they work offline. Turn off any kind in Settings → Notifications.'),
      ),
      Feature(
        LucideIcons.wifiOff,
        tr('Works offline'),
        tr("A copy of your data stays on the phone. Entries and moods made offline — for any date — sync when you're back online."),
      ),
      Feature(
        LucideIcons.appWindow,
        tr('Home-screen widgets'),
        tr('Spent today with a quick +, this month, your wallets, bills due, and a mood check-in you tap to log.'),
      ),
      Feature(
        LucideIcons.messageSquareText,
        tr('bKash / Nagad messages'),
        tr('Share a payment message to Catalyst (or paste it in Settings) and the app suggests the entry. It\'s read on '
            'the phone only, and nothing is saved until you add it.'),
      ),
      Feature(
        LucideIcons.download,
        tr('Updates'),
        playStore
            ? tr("Google Play keeps the app up to date; after each update it shows what's new.")
            : tr("The app tells you as soon as a new version is out — it looks every time it opens — and Update downloads it; afterwards it shows what's new."),
      ),
    ]),
    FeatureGroup(tr('Your'), tr('way'), [
      Feature(LucideIcons.languages, 'বাংলা', tr('The whole app in Bangla, with Bengali dates and digits.')),
      Feature(LucideIcons.coins, tr('Currency'), tr('Taka by default; switch to dollar, Canadian dollar, euro, rupee and more. Nothing is converted.')),
      Feature(LucideIcons.sunMoon, tr('Dark and light'), tr('Dark by default — switch any time from More.')),
      Feature(
        LucideIcons.slidersHorizontal,
        tr('Your dashboard'),
        tr('Choose in Settings which sections the dashboard shows, and in what order — the web follows the same choice.'),
      ),
      Feature(
        LucideIcons.shapes,
        tr('Categories your way'),
        tr('An icon and a color for each, in the order you want — the entry screen lists them the same way.'),
      ),
    ]),
    FeatureGroup(tr('Account'), tr('& sync'), [
      Feature(
        LucideIcons.refreshCw,
        tr('One account, two apps'),
        tr('The same login and the same data as the web app at {site} — anything added on one shows up on the other.', {'site': site}),
      ),
      Feature(
        LucideIcons.keyRound,
        tr('Sign-in'),
        googleSignIn
            ? tr('Email and password or Google, with Remember me — and Forgot password if you lose it.')
            : tr('Email and password, with Remember me — and Forgot password if you lose it.'),
      ),
      Feature(LucideIcons.shieldCheck, tr('Private'), tr('Your entries are locked to your account — no one else can read them.')),
      Feature(
        LucideIcons.monitorSmartphone,
        tr('Signed-in devices'),
        tr('See everywhere your account is signed in, in Settings → Account. Remove any one device, or sign out of all of them.'),
      ),
      Feature(LucideIcons.eraser, tr('Erase my data'), tr('Deletes every entry but keeps the account — to start fresh.')),
      Feature(LucideIcons.userX, tr('Delete account'), tr('Removes the account and everything in it, from Settings.')),
    ]),
  ];
}
