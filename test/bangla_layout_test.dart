// Every screen on a small phone (360 dp wide), in Bangla and English: Bengali
// text runs longer, so this catches anything that would overflow or clip.
import 'package:catalyst/data/app_state.dart';
import 'package:catalyst/data/devices.dart';
import 'package:catalyst/data/features.dart';
import 'package:catalyst/data/insights.dart';
import 'package:catalyst/data/metal_prices.dart';
import 'package:catalyst/models.dart';
import 'package:catalyst/screens/about_screen.dart';
import 'package:catalyst/screens/auth_screen.dart';
import 'package:catalyst/screens/bills_screen.dart';
import 'package:catalyst/screens/boards_screen.dart';
import 'package:catalyst/screens/budgets_screen.dart';
import 'package:catalyst/screens/calendar_screen.dart';
import 'package:catalyst/screens/challenges_screen.dart';
import 'package:catalyst/screens/dashboard_screen.dart';
import 'package:catalyst/screens/dhar_screen.dart';
import 'package:catalyst/screens/entry_sheet.dart';
import 'package:catalyst/screens/goals_screen.dart';
import 'package:catalyst/screens/journal_screen.dart';
import 'package:catalyst/screens/ledger_screen.dart';
import 'package:catalyst/screens/mood_log_screen.dart';
import 'package:catalyst/screens/price_sheet.dart';
import 'package:catalyst/screens/recurring_screen.dart';
import 'package:catalyst/screens/settings_screen.dart';
import 'package:catalyst/screens/shell.dart';
import 'package:catalyst/screens/sms_review_sheet.dart';
import 'package:catalyst/services/sms.dart';
import 'package:catalyst/screens/wallets_screen.dart';
import 'package:catalyst/screens/zakat_screen.dart';
import 'package:catalyst/services/updates.dart';
import 'package:catalyst/services/whats_new.dart';
import 'package:catalyst/theme/app_theme.dart';
import 'package:catalyst/theme/palette.dart';
import 'package:catalyst/theme/theme_controller.dart';
import 'package:catalyst/util/currency.dart';
import 'package:catalyst/util/format.dart';
import 'package:catalyst/util/i18n.dart';
import 'package:catalyst/util/recurring.dart';
import 'package:catalyst/util/zakat.dart';
import 'package:catalyst/widgets/ai_insights.dart';
import 'package:catalyst/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_app.dart';

final _today = DateTime.now();
String _day(int ago) => toDateKey(_today.subtract(Duration(days: ago)));

Txn _txn(String id, Kind kind, double amount, String cat, int ago, {String note = '', String? wallet}) => Txn(
      id: id,
      kind: kind,
      amount: amount,
      categoryId: null,
      categoryName: cat,
      place: ago.isEven ? 'Agora' : '',
      note: note,
      occurredOn: _day(ago),
      occurredAt: '${_day(ago)}T08:00:00.000Z',
      createdAt: '',
      walletId: wallet,
    );

/// A busy month: entries, moods, budgets, goals, bills, wallets, dhar, a board.
FakeApp _app() {
  final app = seeded()
    ..walletsReady = true
    ..categories = [
      for (final (i, c) in defaultExpenseCategories.indexed) Category(id: 'e$i', name: c.$1, kind: Kind.expense, color: c.$2, sort: i),
      for (final (i, c) in defaultIncomeCategories.indexed) Category(id: 'i$i', name: c.$1, kind: Kind.income, color: c.$2, sort: i),
    ]
    ..transactions = [
      for (var i = 0; i < 24; i++) _txn('t$i', Kind.expense, 120.0 + i * 37, defaultExpenseCategories[i % 10].$1, i % 20, note: i % 3 == 0 ? 'lunch with friends' : '', wallet: i.isEven ? 'cash' : 'bk'),
      _txn('in1', Kind.income, 65000, 'Salary', 3, note: 'October pay', wallet: 'bk'),
      _txn('sv1', Kind.saving, 5000, 'Saving', 5),
    ]
    ..moods = [
      for (var i = 0; i < 12; i++)
        MoodLog(id: 'm$i', mood: 1 + i % 5, note: '', tags: [moodTags[i % moodTags.length]], loggedOn: _day(i), loggedAt: '${_day(i)}T15:00:00.000Z', createdAt: ''),
    ]
    ..budgets = const [Budget(id: 'b1', categoryId: 'e0', categoryName: 'Food', amount: 3000, period: 'monthly')]
    ..goals = [Goal(id: 'g1', title: 'New laptop', targetAmount: 120000, savedAmount: 35000, dueOn: _day(-90))]
    ..bills = [
      Bill(id: 'bl1', name: 'Internet', amount: 1200, dueOn: _day(2), recurrence: 'monthly', isPaid: false, walletId: 'bk'),
      Bill(id: 'bl2', name: 'Electricity', amount: 2450, dueOn: _day(-1), recurrence: 'monthly', isPaid: false),
    ]
    ..wallets = const [
      Wallet(id: 'cash', name: 'Cash', kind: WalletKind.cash, color: '#2E8159', openingBalance: 12000, sort: 0, archived: false),
      Wallet(id: 'bk', name: 'bKash', kind: WalletKind.mobile, color: '#E2136E', openingBalance: 3400, sort: 1, archived: false),
      Wallet(id: 'ng', name: 'Nagad', kind: WalletKind.mobile, color: '#F26522', openingBalance: 0, sort: 2, archived: false),
      Wallet(id: 'bank', name: 'Bank', kind: WalletKind.bank, color: '#3D80BC', openingBalance: 250000, sort: 3, archived: false),
    ]
    ..transfers = [
      Transfer(id: 'tr1', fromWallet: 'bk', toWallet: 'cash', amount: 1000, note: 'Cash out', occurredOn: _day(4), occurredAt: '', createdAt: ''),
    ]
    ..debts = [
      Debt(id: 'd1', person: 'Rafi', direction: DebtDirection.lent, amount: 2000, note: 'Phone repair', walletId: 'cash', occurredOn: _day(9), dueOn: _day(-1), closed: false, createdAt: ''),
      Debt(id: 'd2', person: 'Mitu', direction: DebtDirection.borrowed, amount: 800, note: '', walletId: 'bk', occurredOn: _day(3), dueOn: null, closed: false, createdAt: ''),
    ]
    ..debtPayments = [DebtPayment(id: 'p1', debtId: 'd1', amount: 500, walletId: 'bk', paidOn: _day(2), note: '', createdAt: '')]
    ..recurringReady = true
    ..recurring = [
      RecurringRule(
        id: 'r1',
        name: 'October pay',
        kind: Kind.income,
        amount: 65000,
        walletId: 'bk',
        schedule: Schedule(frequency: Frequency.twiceMonthly, day1: 1, day2: 15, time: '09:00', startOn: _day(60)),
        nextOn: _day(-5),
      ),
      RecurringRule(
        id: 'r2',
        name: 'Netflix Premium family plan',
        kind: Kind.expense,
        amount: 1450,
        schedule: Schedule(frequency: Frequency.weekly, every: 2, day1: 3, time: '20:30', startOn: _day(30)),
        nextOn: _day(-2),
        paused: true,
      ),
    ]
    ..challenges = [
      Challenge(id: 'c1', kind: ChallengeKind.spendUnder, target: 15000, startOn: _day(3), days: 14),
      Challenge(id: 'c2', kind: ChallengeKind.skipCategory, target: 0, categoryName: 'Entertainment', startOn: _day(40), days: 21),
      Challenge(id: 'c3', kind: ChallengeKind.noSpend, target: 3, startOn: _day(30), days: 7),
    ]
    ..zakat = const ZakatInputs(goldPrice: 185000, silverPrice: 3200, gold: 2.5, silver: 10, cash: 40000)
    ..dashboardHidden = [];
  return app;
}

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget _host(AppState app, Widget child) => ChangeNotifierProvider<AppState>.value(
      value: app,
      child: MaterialApp(theme: buildTheme(Palette.light), home: Scaffold(body: child)),
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    setCurrency('BDT');
    await setAppLang('bn');
    AiInsightsCard.request = ({required topic, required period, required start, required generate}) async => InsightResult.fromJson({
          'insight': {
            'headline': 'খরচ নিয়ন্ত্রণে আছে',
            'summary': 'এ মাসে খাবারে সবচেয়ে বেশি খরচ হয়েছে, তবে মোটামুটি ঠিক আছে।',
            'highlights': ['বাজারে খরচ কমেছে'],
            'suggestions': [
              {'title': 'বাইরে খাওয়া কমান', 'detail': 'সপ্তাহে দুই দিন কম খেলেই অনেকটা বাঁচবে।'},
            ],
          },
          'generatedAt': DateTime.now().toIso8601String(),
          'stale': false,
          'empty': false,
        });
    Updates.current = '';
    Updates.readVersion = () async => '1.4.0';
    Updates.fetchLatest = () async => null;
    WhatsNew.readInstall = () async => (version: '1.4.0', updated: false);
    metalPrices = (_) async => (prices: (gold: 15000.0, silver: 180.0), updatedAt: DateTime(2026, 10, 20, 9, 30));
  });
  tearDown(() async {
    AiInsightsCard.request = requestInsight;
    metalPrices = fetchMetalPrices;
    await setAppLang('en');
  });

  /// Scroll [scrollable] through, then expect nothing overflowed.
  Future<void> scrolledThrough(WidgetTester tester, Finder scrollable, String what) async {
    for (var i = 0; i < 10; i++) {
      await tester.drag(scrollable, const Offset(0, -500), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
    }
    final error = tester.takeException();
    if (error is FlutterError) debugPrint('$what: ${error.toStringDeep()}');
    expect(error, isNull, reason: what);
  }

  final screens = <String, Widget Function()>{
    'calendar': () => const CalendarScreen(),
    'dashboard': () => DashboardScreen(onCustomize: () {}),
    'ledger': () => const LedgerScreen(),
    'journal': () => const JournalScreen(),
    'mood log': () => const MoodLogScreen(),
    'to-do board': () => const BoardsScreen(kind: BoardKind.todo),
    'budgets': () => const BudgetsScreen(),
    'goals': () => const GoalsScreen(),
    'bills': () => const BillsScreen(),
    'wallets': () => const WalletsScreen(),
    'dhar': () => const DharScreen(),
    'recurring': () => const RecurringScreen(),
    'streaks & challenges': () => const ChallengesScreen(),
    'zakat': () => const ZakatScreen(),
    'settings': () => const SettingsScreen(),
    'about the app': () => const AboutScreen(),
  };

  for (final lang in ['bn', 'en']) {
    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets('$name fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})', (tester) async {
        await setAppLang(lang);
        await _phone(tester);
        await tester.pumpWidget(_host(_app(), build()));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(seconds: 1));
        // Scroll through the whole page so everything below the fold lays out too.
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) {
          for (var i = 0; i < 12; i++) {
            await tester.drag(list.first, const Offset(0, -500), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 50));
          }
        }
        final error = tester.takeException();
        if (error is FlutterError) debugPrint(error.toStringDeep()); // which widget, if one overflows
        expect(error, isNull);
      });
    }
  }

  for (final lang in ['bn', 'en']) {
    testWidgets("every settings page fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      await tester.pumpWidget(_host(_app(), const SettingsScreen()));
      await tester.pump(const Duration(milliseconds: 50));
      for (final page in SettingsPage.values) {
        openSettingsPage(tester.element(find.byType(SettingsScreen)), page);
        await tester.pumpAndSettle();
        for (var i = 0; i < 8; i++) {
          await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -500), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 50));
        }
        final error = tester.takeException();
        if (error is FlutterError) debugPrint('$page: ${error.toStringDeep()}');
        expect(error, isNull, reason: '$page');
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets("signed-in devices fit a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      final list = Devices.list, touch = Devices.touch;
      addTearDown(() {
        Devices.list = list;
        Devices.touch = touch;
      });
      Map<String, dynamic> row(String id, String name, bool current) => {
            'session_id': id, 'name': name, 'platform': 'web', 'user_agent': '', 'signed_in_at': '2026-10-21T08:00:00Z', 'last_seen': '2026-11-04T18:45:00Z', 'is_current': current,
          };
      Devices.touch = () async {};
      Devices.list = () async => [
            DeviceLogin.fromRow(row('a', 'Samsung Internet · Android', true)),
            DeviceLogin.fromRow(row('b', 'A phone with a really rather long model name SM-S918B/DS', false)),
            DeviceLogin.fromRow(row('c', '', false)),
          ];
      await tester.pumpWidget(_host(_app(), const SettingsScreen()));
      await tester.pump(const Duration(milliseconds: 50));
      openSettingsPage(tester.element(find.byType(SettingsScreen)), SettingsPage.account);
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -300), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 50));
      }
      final error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull);
      expect(find.byType(HairlineButton), findsWidgets);
    });

    testWidgets("the prices to add fit a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      Txn priceless(String id, String note) => _txn(id, Kind.expense, 0, 'Groceries', 0, note: note);
      final app = _app()
        ..transactions = [
          for (var i = 0; i < 8; i++) priceless('p$i', i.isEven ? 'A long name for something bought at the shop, with its brand and size' : 'Eggs'),
        ];
      await tester.pumpWidget(_host(app, const LedgerScreen()));
      await tester.pumpAndSettle();
      final addPrice = find.text(lang == 'bn' ? 'দাম যোগ করুন' : 'Add price');
      // Below the AI card on a phone this small, and the list only builds what's near.
      for (var i = 0; i < 12 && addPrice.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.ensureVisible(addPrice.first);
      await tester.pumpAndSettle();
      var error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull, reason: 'the ledger with Add price');
      await tester.tap(addPrice.first);
      await tester.pumpAndSettle();
      expect(find.byType(PriceSheet), findsOneWidget);
      await tester.drag(find.descendant(of: find.byType(PriceSheet), matching: find.byType(Scrollable)).first, const Offset(0, -300), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
      error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull, reason: 'the sheet');
    });

    testWidgets("the question about a bought item's expense fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      final app = _app()
        ..boards = [const Board(id: 'l', name: 'Groceries', kind: BoardKind.shopping, sort: 0)]
        ..boardColumns = [
          const BoardColumn(id: 'a', boardId: 'l', name: 'To buy', sort: 0),
          const BoardColumn(id: 'b', boardId: 'l', name: 'Bought', sort: 1),
        ]
        ..tickets = [const Ticket(id: 't', boardId: 'l', columnId: 'b', number: 1, title: 'Milk', description: '', priority: TicketPriority.medium, dueOn: null, amount: 120, sort: 1)]
        ..transactions = [
          Txn.fromRow({'id': 'x', 'kind': 'expense', 'amount': 120, 'category_name': 'Groceries', 'note': 'Milk', 'occurred_on': _day(0), 'occurred_at': '${_day(0)}T08:00:00Z', 'ticket_id': 't'}),
        ];
      await tester.pumpWidget(_host(app, Builder(builder: (c) => TextButton(onPressed: () => placeAsking(c, 't', 'a', ['t']), child: const Text('move')))));
      await tester.tap(find.text('move'));
      await tester.pumpAndSettle();
      final error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets("the login screen fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      final theme = await ThemeController.load();
      await tester.pumpWidget(MultiProvider(
        providers: [ChangeNotifierProvider.value(value: theme), ChangeNotifierProvider<AppState>.value(value: _app())],
        child: MaterialApp(theme: buildTheme(Palette.light), home: const AuthScreen()),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(Checkbox), findsOneWidget);
      await scrolledThrough(tester, find.byType(Scrollable).first, 'login');
    });

    testWidgets("the category icon picker fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      await tester.pumpWidget(_host(_app(), const SettingsScreen()));
      openSettingsPage(tester.element(find.byType(SettingsScreen)), SettingsPage.expenseCategories);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CategoryBadge).at(1)); // the first category's (0 is the new one's)
      await tester.pumpAndSettle();
      expect(find.byTooltip(lang == 'bn' ? 'অটো — নাম দেখে' : 'Auto — from the name'), findsOneWidget);
      await scrolledThrough(tester, find.byType(CustomScrollView).last, 'icon picker');
    });

    testWidgets("zakat without live prices fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      metalPrices = (_) async => null;
      await tester.pumpWidget(_host(_app(), const ZakatScreen()));
      await tester.pump();
      await tester.pump();
      await scrolledThrough(tester, find.byType(Scrollable).first, 'zakat offline');
      expect(find.text(lang == 'bn' ? 'এখন আনা গেল না — নিচে দাম লিখুন।' : "Couldn't fetch them right now — type the prices below."), findsOneWidget);
    });

    testWidgets("the what's-new pop-up fits a small phone (${lang == 'bn' ? 'Bangla' : 'English'})", (tester) async {
      await setAppLang(lang);
      await _phone(tester);
      late BuildContext context;
      await tester.pumpWidget(_host(_app(), Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));
      showWhatsNew(context, releases());
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewDialog), findsOneWidget);
      final list = find.descendant(of: find.byType(WhatsNewDialog), matching: find.byType(Scrollable)).first;
      for (var i = 0; i < 6; i++) {
        await tester.drag(list, const Offset(0, -400), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 50));
      }
      final error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull);
      expect(find.text(lang == 'bn' ? 'সব ফিচার' : 'All features'), findsOneWidget);
    });
  }

  testWidgets('the shell, the More sheet and the new-entry sheet in Bangla', (tester) async {
    await _phone(tester);
    final theme = await ThemeController.load();
    await tester.pumpWidget(MultiProvider(
      providers: [ChangeNotifierProvider.value(value: theme), ChangeNotifierProvider<AppState>.value(value: _app())],
      child: MaterialApp(theme: buildTheme(Palette.night), home: const AppShell()),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ক্যালেন্ডার'), findsOneWidget);
    await tester.tap(find.text('আরও'));
    await tester.pumpAndSettle();
    expect(find.text('ওয়ালেট'), findsOneWidget);
    expect(find.text('ধার'), findsOneWidget);
    await tester.tap(find.text('নতুন এন্ট্রি'));
    await tester.pumpAndSettle();
    expect(find.text('পরিমাণ'), findsWidgets);
    for (final tab in ['মুড', 'সঞ্চয়']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(EntrySheet), findsOneWidget);
  });

  testWidgets('the sheets in Bangla: add wallet, edit bill, dhar payment, SMS review', (tester) async {
    await _phone(tester);
    final app = _app();
    Future<void> settle() async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // A fresh app for each screen (a sheet left open would otherwise stay on top).
    Future<void> show(Widget screen) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_host(app, screen));
      await settle();
    }

    await show(const WalletsScreen());
    // Below the four wallet cards: scroll it into view first.
    await tester.scrollUntilVisible(find.text('ওয়ালেট যোগ করুন'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('ওয়ালেট যোগ করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ওয়ালেট যোগ করুন'));
    await settle();
    expect(find.text('নতুন ওয়ালেট'), findsOneWidget);

    await show(const BillsScreen());
    await tester.scrollUntilVisible(find.byTooltip('Internet এডিট করুন'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byTooltip('Internet এডিট করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Internet এডিট করুন'));
    await settle();
    expect(find.text('বিল এডিট'), findsOneWidget);

    await show(const DharScreen());
    await tester.scrollUntilVisible(find.text('কিছু ফেরত পেয়েছি'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('কিছু ফেরত পেয়েছি'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('কিছু ফেরত পেয়েছি'));
    await settle();
    expect(find.text('লিখে রাখুন'), findsOneWidget);

    final now = DateTime.now();
    final messages = [
      parseSms('Payment Tk 350.00 to Daraz successful. Fee Tk 0.00. TrxID BJ72AB3C4D at ${fmt(now, 'dd/MM/yyyy HH:mm')}', address: 'bKash', received: now, smsId: '1')!,
      parseSms('Cash Out Tk 1,000.00 to 01612345678 successful. Fee Tk 18.50. TrxID BJ74QR7S8T at ${fmt(now, 'dd/MM/yyyy HH:mm')}', address: 'bKash', received: now, smsId: '2')!,
      parseSms('Money Received.\nAmount: Tk 300.00\nSender: 01812345678\nTxnID: 7A2B3C4D\nBalance: Tk 1,050.00', address: 'NAGAD', received: now, smsId: '3')!,
    ];
    await show(Builder(builder: (context) => TextButton(onPressed: () => openSmsReview(context, messages), child: const Text('open'))));
    await tester.tap(find.text('open'));
    await settle();
    expect(find.text('৩টি যোগ করুন'), findsOneWidget);

    await show(const RecurringScreen());
    await tester.tap(find.text('নিয়মিত এন্ট্রি যোগ করুন'));
    await settle();
    expect(find.text('নতুন নিয়মিত এন্ট্রি'), findsOneWidget);
    for (final often in ['মাসে দুবার', 'প্রতি ২ সপ্তাহে', 'প্রতি বছর']) {
      await tester.tap(find.byType(AppDropdown).first);
      await settle();
      await tester.tap(find.text(often).last);
      await settle();
    }

    await show(const ChallengesScreen());
    await tester.scrollUntilVisible(find.text('চ্যালেঞ্জ শুরু করুন'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('চ্যালেঞ্জ শুরু করুন'));
    await settle();
    for (final kind in ['নির্দিষ্ট খরচের মধ্যে', 'একটি ক্যাটাগরি বাদ', 'নির্দিষ্ট সঞ্চয়', 'প্রতিদিন লেখা']) {
      await tester.tap(find.text(kind));
      await settle();
    }
  });
}
