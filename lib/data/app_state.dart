// Central client store — port of the web app's AppDataProvider (use-app-data.tsx).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, SignOutScope, Supabase;

import '../config.dart';
import '../models.dart';
import '../util/currency.dart';
import '../util/format.dart';
import '../util/habits.dart';
import '../util/i18n.dart';
import '../util/money.dart';
import '../util/recurring.dart';
import '../util/zakat.dart';
import 'devices.dart';
import 'money_db.dart';
import 'offline.dart';
import 'repo.dart';

// Keys for the hidden dashboard sections and their order, both locally and in user metadata.
const _dashboardHiddenKey = 'dashboardHidden';
const _dashboardOrderKey = 'dashboardOrder';
final _sectionIds = {for (final s in dashboardSections) s.$1};

/// Categories in the database's order: by kind, then their sort number, then
/// name. A new category gets the lowest number of its kind, so it comes first.
List<Category> orderCategories(Iterable<Category> list) => [...list]
  ..sort((a, b) {
    final kind = a.kind.name.compareTo(b.kind.name);
    if (kind != 0) return kind;
    final sort = a.sort.compareTo(b.sort);
    return sort != 0 ? sort : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

/// Notification settings — in the account's preferences, so the web, this app
/// and the web's reminders job all follow the same ones (the web's
/// lib/reminders.ts). Settings → Notifications turns each kind on or off.
class ReminderPrefs {
  const ReminderPrefs({
    this.checkin = true,
    this.checkinTime = '21:00',
    this.bills = true,
    this.budgets = true,
    this.dhar = true,
    this.recurring = true,
    this.moodSpend = true,
    this.streaks = true,
    this.challenges = true,
    this.prices = true,
    this.updates = true,
  });

  final bool checkin; // evening "how was today?"
  final String checkinTime; // HH:mm, local
  final bool bills; // the day before a bill is due
  final bool budgets; // at 80% and 100% of a monthly budget
  final bool dhar; // the day before money lent or borrowed is due back
  final bool recurring; // a recurring income or expense was added
  final bool moodSpend; // a lot spent on a low-mood day
  final bool streaks; // streak milestones, and a streak about to end
  final bool challenges; // a challenge won, missed, or on its last day
  final bool prices; // something marked as bought still has no price
  final bool updates; // a new version of the app (not a kind in the Google Play build, which Play updates)

  /// How many kinds are on, of all of them (the check-in time isn't a kind).
  int get onCount =>
      [checkin, bills, budgets, dhar, recurring, moodSpend, streaks, challenges, prices, if (!playStore) updates].where((on) => on).length;
  static const kinds = playStore ? 9 : 10;

  factory ReminderPrefs.fromJson(Object? raw) {
    final r = raw is Map ? raw : const {};
    bool flag(String k) => r[k] is bool ? r[k] as bool : true;
    final t = r['checkinTime'];
    return ReminderPrefs(
      checkin: flag('checkin'),
      checkinTime: t is String && RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(t) ? t : '21:00',
      bills: flag('bills'),
      budgets: flag('budgets'),
      dhar: flag('dhar'),
      recurring: flag('recurring'),
      moodSpend: flag('moodSpend'),
      streaks: flag('streaks'),
      challenges: flag('challenges'),
      prices: flag('prices'),
      updates: flag('updates'),
    );
  }

  Map<String, dynamic> toJson() => {
        'checkin': checkin,
        'checkinTime': checkinTime,
        'bills': bills,
        'budgets': budgets,
        'dhar': dhar,
        'recurring': recurring,
        'moodSpend': moodSpend,
        'streaks': streaks,
        'challenges': challenges,
        'prices': prices,
        'updates': updates,
      };

  ReminderPrefs copyWith({
    bool? checkin,
    String? checkinTime,
    bool? bills,
    bool? budgets,
    bool? dhar,
    bool? recurring,
    bool? moodSpend,
    bool? streaks,
    bool? challenges,
    bool? prices,
    bool? updates,
  }) =>
      ReminderPrefs(
        checkin: checkin ?? this.checkin,
        checkinTime: checkinTime ?? this.checkinTime,
        bills: bills ?? this.bills,
        budgets: budgets ?? this.budgets,
        dhar: dhar ?? this.dhar,
        recurring: recurring ?? this.recurring,
        moodSpend: moodSpend ?? this.moodSpend,
        streaks: streaks ?? this.streaks,
        challenges: challenges ?? this.challenges,
        prices: prices ?? this.prices,
        updates: updates ?? this.updates,
      );
}

/// Something worth a notification: a mood-spend alert, a streak milestone, a
/// challenge won, missed or on its last day. The shell shows it on the phone (or
/// as a snack bar when notifications aren't allowed).
class AppAlert {
  const AppAlert(this.title, this.body, {this.target = 'dashboard'});

  final String title;
  final String body;
  final String target; // what tapping it opens
}

/// A new recurring entry's fields (where it's got to, its timezone and pause come later).
typedef RecurringInput = ({String name, Kind kind, double amount, String? categoryId, String? walletId, Schedule schedule});

/// What paying a bill changed, so Undo can put it back.
typedef BillPayment = ({String billId, String txnId, String dueOn, bool isPaid, String? lastPaidTxn});

class AppState extends ChangeNotifier {
  /// The database calls behind bills, wallets, transfers and dhar (tests swap it).
  MoneyDb db = const MoneyDb();

  bool loading = true;
  bool _started = false;

  List<Category> categories = [];
  List<Txn> transactions = [];
  List<MoodLog> moods = [];
  List<Budget> budgets = [];
  List<Goal> goals = [];
  List<Bill> bills = [];
  List<JournalEntry> journal = [];
  List<Activity> activities = [];
  List<ActivityLog> activityLogs = [];
  List<Board> boards = [];
  List<BoardColumn> boardColumns = [];
  List<Ticket> tickets = [];
  List<Wallet> wallets = [];
  List<Transfer> transfers = [];
  List<Debt> debts = [];
  List<DebtPayment> debtPayments = [];

  /// False until the database has the wallets update (db/supabase.sql).
  bool walletsReady = false;

  /// Incomes and expenses that log themselves, and challenges.
  List<RecurringRule> recurring = [];
  List<Challenge> challenges = [];

  /// False until the database has the 1.5 update (recurring, challenges).
  bool recurringReady = false;

  /// The phone's timezone (recurring entries keep their time in it). Tests swap it.
  static Future<String> Function() deviceTimezone = _platformTimezone;

  /// The account's currency (BDT unless changed in Settings — shared with the web).
  String currency = 'BDT';

  /// Reminder settings (shared with the web).
  ReminderPrefs reminders = const ReminderPrefs();

  /// The zakat calculator's figures (shared with the web).
  ZakatInputs zakat = const ZakatInputs();
  Timer? _zakatSave;

  /// The interface language, 'en' or 'bn' (shared with the web).
  String lang = appLang;

  /// Short notices for the screen (budget alerts, offline saves); the shell shows them.
  final notices = StreamController<String>.broadcast();

  /// Moments worth a phone notification (mood-spend, streaks, challenges); the shell posts them.
  final alerts = StreamController<AppAlert>.broadcast();

  /// True while the app shows the copy saved on this phone (no connection at the
  /// last load), from [offlineSince].
  bool offline = false;
  DateTime? offlineSince;
  Timer? _retry;
  Timer? _recurringTick; // while the app is open, a recurring entry due now is logged within a minute
  Timer? _sessionTick; // while the app is open, a login removed from another device ends within a couple of minutes
  final Set<String> _offlineFails = {};

  /// Entries and moods made offline, still waiting to be sent.
  int get unsent => Outbox.instance.ops.length;
  Set<String> get unsentIds => Outbox.instance.unsentIds;

  final Set<String> _prefsTouched = {};

  /// The board last opened per kind (this device): the boards screen shows it,
  /// and the + scanner adds to it.
  final selectedBoards = <BoardKind, String>{};

  /// Vault Mode: every income also adds to the savings pool and every expense
  /// draws from it, so savings reflect true net flow. (Per device, like the web.)
  bool vaultMode = false;

  /// Dashboard sections hidden in Settings (null until read). Hiding only
  /// changes what the dashboard renders — the data behind it is untouched.
  List<String>? dashboardHidden;
  bool _dashboardTouched = false;
  Future<void> _dashboardSave = Future.value();

  /// Every dashboard section in the order chosen in Settings (the ones you care
  /// about most at the top).
  List<String> dashboardOrder = orderDashboardSections(null);
  bool _orderTouched = false;

  /// Load everything once per signed-in session.
  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await load();
  }

  Future<T> _safe<T>(Future<T> Function() fn, T fallback, String name) async {
    try {
      return await fn();
    } catch (e) {
      debugPrint('[catalyst] could not load $name: $e');
      if (isOffline(e)) _offlineFails.add(name);
      return fallback;
    }
  }

  /// The signed-in account (null in tests and when signed out).
  static String? get _uid {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// (Re)load every collection — each one independently, so one missing table
  /// degrades gracefully instead of breaking the whole app.
  Future<void> load() async {
    unawaited(_lookAfterLogin());
    _sessionTick ??= Timer.periodic(const Duration(minutes: 2), (_) => checkSession());
    final prefs = await SharedPreferences.getInstance();
    vaultMode = prefs.getBool('vaultMode') ?? false;
    currency = setCurrency(prefs.getString('currency') ?? currency).code;
    reminders = ReminderPrefs.fromJson(_decode(prefs.getString('reminders')));
    zakat = ZakatInputs.fromJson(_decode(prefs.getString('zakat')));
    for (final k in BoardKind.values) {
      final id = prefs.getString('board:${k.name}');
      if (id != null) selectedBoards.putIfAbsent(k, () => id);
    }
    if (dashboardHidden == null) {
      dashboardHidden = _parseHidden(_decode(prefs.getString(_dashboardHiddenKey))) ?? [];
      if (!_orderTouched) dashboardOrder = orderDashboardSections(_decode(prefs.getString(_dashboardOrderKey)));
      notifyListeners();
      unawaited(_loadRemotePrefs(prefs));
    }

    final uid = _uid;
    if (uid != null) await Outbox.instance.load(uid);
    _offlineFails.clear();
    final results = await Future.wait<Object>([
      _safe(Repo.listCategories, <Category>[], 'categories'),
      _safe(Repo.listTransactions, <Txn>[], 'transactions'),
      _safe(Repo.listMoods, <MoodLog>[], 'moods'),
      _safe(Repo.listBudgets, <Budget>[], 'budgets'),
      _safe(Repo.listGoals, <Goal>[], 'goals'),
      _safe(Repo.listBills, <Bill>[], 'bills'),
      _safe(Repo.listJournal, <JournalEntry>[], 'journal'),
      _safe(Repo.listActivities, <Activity>[], 'activities'),
      _safe(Repo.listActivityLogs, <ActivityLog>[], 'activityLogs'),
      _safe(Repo.listBoards, <Board>[], 'boards'),
      _safe(Repo.listBoardColumns, <BoardColumn>[], 'boardColumns'),
      _safe(Repo.listTickets, <Ticket>[], 'tickets'),
      _loadWallets(),
      _safe(Repo.listTransfers, <Transfer>[], 'transfers'),
      _safe(Repo.listDebts, <Debt>[], 'debts'),
      _safe(Repo.listDebtPayments, <DebtPayment>[], 'debtPayments'),
      _loadNewer(),
    ]);

    // No connection: open on the copy saved on this phone, plus what's waiting to be sent.
    if (_offlineFails.contains('transactions') || _offlineFails.contains('categories')) {
      final copy = uid == null ? null : await OfflineCopy.read(uid);
      offline = true;
      offlineSince = copy?.savedAt;
      if (copy != null) _restore(copy.tables, copy.walletsReady);
      _applyOutbox();
      loading = false;
      notifyListeners();
      _startRetry();
      return;
    }
    offline = false;
    offlineSince = null;

    var cats = results[0] as List<Category>;
    if (cats.isEmpty) cats = await _safe(Repo.seedDefaultCategories, <Category>[], 'seedCategories');
    // Defensive de-dupe by kind+name (hides duplicate rows from older double-seeds).
    final seen = <String>{};
    cats = cats.where((c) => seen.add('${c.kind.name}:${c.name.toLowerCase()}')).toList();
    // Ensure the special "Break saving" expense category exists.
    final hasBreak = cats.any((c) => c.kind == Kind.expense && c.name.toLowerCase() == breakSaving.toLowerCase());
    if (!hasBreak) {
      try {
        cats = [
          ...cats,
          await Repo.addCategory(
            name: breakSaving,
            kind: Kind.expense,
            color: '#3D80BC',
            sort: cats.where((c) => c.kind == Kind.expense).length,
          ),
        ];
      } catch (e) {
        debugPrint('[catalyst] could not ensure Break saving category: $e');
      }
    }

    categories = cats;
    transactions = results[1] as List<Txn>;
    moods = results[2] as List<MoodLog>;
    budgets = results[3] as List<Budget>;
    goals = results[4] as List<Goal>;
    bills = results[5] as List<Bill>;
    journal = results[6] as List<JournalEntry>;
    activities = results[7] as List<Activity>;
    activityLogs = results[8] as List<ActivityLog>;
    boards = results[9] as List<Board>;
    boardColumns = results[10] as List<BoardColumn>;
    tickets = results[11] as List<Ticket>;
    final w = results[12] as (bool, List<Wallet>);
    walletsReady = w.$1;
    wallets = w.$2;
    transfers = results[13] as List<Transfer>;
    debts = results[14] as List<Debt>;
    debtPayments = results[15] as List<DebtPayment>;
    final newer = results[16] as (bool, List<RecurringRule>, List<Challenge>);
    recurringReady = newer.$1;
    recurring = newer.$2;
    challenges = newer.$3;
    _applyOutbox();
    loading = false;
    notifyListeners();
    if (uid != null) unawaited(OfflineCopy.save(uid, Map.of(Repo.lastRows), walletsReady: walletsReady));
    if (unsent > 0) unawaited(syncOutbox());
    if (unsent == 0) _stopRetry();
    if (recurringReady) {
      unawaited(runRecurring());
      _recurringTick ??= Timer.periodic(const Duration(minutes: 1), (_) => runRecurring());
    }
  }

  /// Recurring entries and challenges need the 1.5 database update; until then they're off.
  Future<(bool, List<RecurringRule>, List<Challenge>)> _loadNewer() async {
    try {
      final r = await Future.wait<Object>([Repo.listRecurring(), Repo.listChallenges()]);
      return (true, r[0] as List<RecurringRule>, r[1] as List<Challenge>);
    } catch (e) {
      debugPrint('[catalyst] recurring entries and challenges unavailable — run db/supabase.sql? $e');
      if (isOffline(e)) _offlineFails.add('recurring');
      return (false, <RecurringRule>[], <Challenge>[]);
    }
  }

  /// The lists from the saved copy's rows (the same fromRow the server's go through).
  void _restore(Map<String, List<Map<String, dynamic>>> t, bool ready) {
    List<T> rows<T>(String table, T Function(Map<String, dynamic>) from) {
      final out = <T>[];
      for (final r in t[table] ?? const <Map<String, dynamic>>[]) {
        try {
          out.add(from(r));
        } catch (_) {}
      }
      return out;
    }

    categories = rows('categories', Category.fromRow);
    transactions = rows('transactions', Txn.fromRow);
    moods = rows('mood_logs', MoodLog.fromRow);
    budgets = rows('budgets', Budget.fromRow);
    goals = rows('goals', Goal.fromRow);
    bills = rows('bills', Bill.fromRow);
    journal = rows('journal_entries', JournalEntry.fromRow);
    activities = rows('activities', Activity.fromRow);
    activityLogs = rows('activity_logs', ActivityLog.fromRow);
    boards = rows('boards', Board.fromRow);
    boardColumns = rows('board_columns', BoardColumn.fromRow);
    tickets = rows('tickets', Ticket.fromRow);
    wallets = rows('wallets', Wallet.fromRow);
    transfers = rows('transfers', Transfer.fromRow);
    debts = rows('debts', Debt.fromRow);
    debtPayments = rows('debt_payments', DebtPayment.fromRow);
    walletsReady = ready && wallets.isNotEmpty;
    recurring = rows('recurring', RecurringRule.fromRow);
    challenges = rows('challenges', Challenge.fromRow);
    recurringReady = t.containsKey('recurring'); // shown; nothing is logged while offline
  }

  static String _nowIso() => DateTime.now().toUtc().toIso8601String();

  /// An entry as the phone knows it before the server has it.
  Txn _localTxn(String id, Map<String, dynamic> row, {Txn? was}) =>
      Txn.fromRow({'wallet_id': was?.walletId, 'ticket_id': was?.ticketId, ...row, 'id': id, 'created_at': was?.createdAt ?? _nowIso()});

  /// Put the outbox's changes over the lists (they aren't on the server yet).
  void _applyOutbox() {
    final ops = Outbox.instance.ops;
    if (ops.isEmpty) return;
    var txns = [...transactions];
    var logs = [...moods];
    for (final o in ops) {
      switch (o.op) {
        case 'addTxn':
          if (!txns.any((t) => t.id == o.id)) txns.add(_localTxn(o.id, o.row));
        case 'editTxn':
          txns = [for (final t in txns) t.id == o.id ? _localTxn(o.id, o.row, was: t) : t];
        case 'deleteTxn':
          txns.removeWhere((t) => t.id == o.id);
        case 'addMood':
          if (!logs.any((m) => m.id == o.id)) logs.add(MoodLog.fromRow({...o.row, 'id': o.id, 'created_at': _nowIso()}));
        case 'editMood':
          logs = [for (final m in logs) m.id == o.id ? MoodLog.fromRow({...o.row, 'id': o.id, 'created_at': m.createdAt}) : m];
        case 'deleteMood':
          logs.removeWhere((m) => m.id == o.id);
      }
    }
    transactions = txns..sort(newestFirst);
    moods = logs..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
  }

  /// A write that couldn't reach the server was kept on the phone instead.
  void _savedOffline() {
    final first = !offline;
    offline = true;
    if (first || unsent == 1) notices.add(tr("Saved on this phone — it'll sync when you're back online."));
    _startRetry();
  }

  /// Send what's waiting; reload once something went through.
  Future<void> syncOutbox() async {
    final sent = await Outbox.instance.flush(
      onRefused: (m) => notices.add(tr("Couldn't sync an entry made offline: {error}", {'error': m})),
    );
    notifyListeners();
    if (sent > 0) {
      notices.add(trn(sent, 'Synced {n} entry made offline.', 'Synced {n} entries made offline.'));
      await load();
    }
  }

  // While offline (or with unsent changes), try again every minute.
  void _startRetry() {
    _retry ??= Timer.periodic(const Duration(minutes: 1), (_) async {
      if (unsent > 0) {
        await syncOutbox();
      } else if (offline) {
        try {
          await Repo.listBudgets();
          await load();
        } catch (_) {}
      } else {
        _stopRetry();
      }
    });
  }

  void _stopRetry() {
    _retry?.cancel();
    _retry = null;
  }

  /// Sign out. The phone's copy of the account's data goes too; entries still
  /// waiting to be sent stay queued for this account's next sign-in.
  Future<void> signOut() async {
    final uid = _uid;
    if (uid != null) await OfflineCopy.clear(uid);
    await Supabase.instance.client.auth.signOut();
  }

  /// Everywhere: every other login first, because that's the step that fails with
  /// no connection — then nothing has changed — and then this one.
  Future<void> signOutEverywhere() async {
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.others);
    await signOut();
  }

  /// Still signed in? Another device can remove this login (Settings → Account): its
  /// token keeps opening the database for a while, but Supabase's own answer is
  /// final. No connection isn't an answer.
  Future<void> checkSession() async {
    try {
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession == null) return;
      await auth.getUser();
    } on AuthException catch (e) {
      if (e.code != 'session_not_found') return;
      Devices.removedHere = true;
      await signOut().catchError((Object e) => debugPrint('[catalyst] could not finish signing out: $e'));
    } catch (e) {
      debugPrint('[catalyst] could not check the login: $e');
    }
  }

  /// Still signed in, and on Settings → Account's list under this phone's name.
  Future<void> _lookAfterLogin() async {
    await checkSession();
    try {
      await Devices.touch();
    } catch (e) {
      debugPrint('[catalyst] could not update this device: $e'); // before the database update, there's no list to be on
    }
  }

  /// After "Erase my data" (the server has deleted every entry): the phone's
  /// copies go too — the saved copy, changes waiting to be sent, the zakat
  /// figures, the notes about alerts already shown — then a fresh load, which
  /// sets up the default categories and wallets again.
  Future<void> afterErase() async {
    final uid = _uid;
    await Outbox.instance.clear();
    if (uid != null) await OfflineCopy.clear(uid);
    final prefs = await SharedPreferences.getInstance();
    final notes = RegExp('^(zakat|challenge-notified|streak-celebrated|mood-spend:|budget-alerts:|board:)');
    for (final k in prefs.getKeys().toList()) {
      if (notes.hasMatch(k)) await prefs.remove(k);
    }
    selectedBoards.clear();
    _zakatSave?.cancel();
    zakat = const ZakatInputs();
    _prefsTouched.add('zakat');
    await Repo.savePrefs({'zakat': null}).catchError((Object e) => debugPrint('[catalyst] could not clear the zakat figures: $e'));
    await load();
  }

  /// Wallets need the newer database update; until it's run they're simply off.
  Future<(bool, List<Wallet>)> _loadWallets() async {
    try {
      final list = await Repo.listWallets();
      return (true, list.isNotEmpty ? list : await Repo.seedDefaultWallets());
    } catch (e) {
      debugPrint('[catalyst] wallets unavailable — run db/supabase.sql? $e');
      return (false, <Wallet>[]);
    }
  }

  /// Forget everything (sign-out).
  void reset() {
    _started = false;
    loading = true;
    categories = [];
    transactions = [];
    moods = [];
    budgets = [];
    goals = [];
    bills = [];
    journal = [];
    activities = [];
    activityLogs = [];
    boards = [];
    boardColumns = [];
    tickets = [];
    wallets = [];
    transfers = [];
    debts = [];
    debtPayments = [];
    walletsReady = false;
    recurring = [];
    challenges = [];
    recurringReady = false;
    offline = false;
    offlineSince = null;
    _stopRetry();
    _recurringTick?.cancel();
    _recurringTick = null;
    _sessionTick?.cancel();
    _sessionTick = null;
    selectedBoards.clear();
    dashboardHidden = null;
    _dashboardTouched = false;
    dashboardOrder = orderDashboardSections(null);
    _orderTouched = false;
    notifyListeners();
  }

  // ---- preferences
  Future<void> setVaultMode(bool on) async {
    vaultMode = on;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('vaultMode', on);
  }

  Future<void> _loadRemotePrefs(SharedPreferences prefs) async {
    try {
      final meta = await Repo.loadPrefs();
      if (!_prefsTouched.contains('currency') && meta['currency'] is String) {
        currency = setCurrency(meta['currency']).code;
        prefs.setString('currency', currency);
      }
      if (!_prefsTouched.contains('reminders') && meta['reminders'] != null) {
        reminders = ReminderPrefs.fromJson(meta['reminders']);
        prefs.setString('reminders', jsonEncode(reminders.toJson()));
      }
      if (!_prefsTouched.contains('zakat') && meta['zakat'] != null) {
        zakat = ZakatInputs.fromJson(meta['zakat']);
        prefs.setString('zakat', jsonEncode(zakat.toJson()));
      }
      if (!_prefsTouched.contains('lang') && (meta['lang'] == 'en' || meta['lang'] == 'bn')) {
        await setAppLang(meta['lang']);
        lang = appLang;
        prefs.setString('lang', lang);
      }
      if (!_dashboardTouched) {
        final remote = _parseHidden(meta[_dashboardHiddenKey]) ?? [];
        dashboardHidden = remote;
        prefs.setString(_dashboardHiddenKey, jsonEncode(remote));
      }
      if (!_orderTouched && meta[_dashboardOrderKey] is List) {
        dashboardOrder = orderDashboardSections(meta[_dashboardOrderKey]);
        prefs.setString(_dashboardOrderKey, jsonEncode(dashboardOrder));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[catalyst] could not load preferences: $e');
    }
  }

  void setDashboardHidden(List<String> ids) {
    _dashboardTouched = true;
    dashboardHidden = ids;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString(_dashboardHiddenKey, jsonEncode(ids)));
    // Chain saves so rapid toggles reach the server in order (last write wins).
    _dashboardSave = _dashboardSave
        .then((_) => Repo.savePrefs({_dashboardHiddenKey: ids}))
        .catchError((Object e) => debugPrint('[catalyst] could not save preferences: $e'));
  }

  void setDashboardOrder(List<String> ids) {
    _orderTouched = true;
    final order = orderDashboardSections(ids);
    dashboardOrder = order;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString(_dashboardOrderKey, jsonEncode(order)));
    _dashboardSave = _dashboardSave
        .then((_) => Repo.savePrefs({_dashboardOrderKey: order}))
        .catchError((Object e) => debugPrint('[catalyst] could not save preferences: $e'));
  }

  void setCurrencyCode(String code) {
    _prefsTouched.add('currency');
    currency = setCurrency(code).code;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('currency', currency));
    Repo.savePrefs({'currency': currency}).catchError((Object e) => debugPrint('[catalyst] could not save the currency: $e'));
  }

  Future<void> setLang(String code) async {
    _prefsTouched.add('lang');
    await setAppLang(code);
    lang = appLang;
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('lang', lang);
    Repo.savePrefs({'lang': lang}).catchError((Object e) => debugPrint('[catalyst] could not save the language: $e'));
  }

  void setReminders(ReminderPrefs r) {
    _prefsTouched.add('reminders');
    reminders = r;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('reminders', jsonEncode(r.toJson())));
    Repo.savePrefs({'reminders': r.toJson()}).catchError((Object e) => debugPrint('[catalyst] could not save reminders: $e'));
  }

  /// The zakat figures: kept on the phone at once, saved to the account a moment
  /// after the last change (each keystroke shouldn't be a request).
  void setZakat(ZakatInputs z) {
    _prefsTouched.add('zakat');
    zakat = z;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('zakat', jsonEncode(z.toJson())));
    _zakatSave?.cancel();
    _zakatSave = Timer(const Duration(milliseconds: 800), () {
      Repo.savePrefs({'zakat': z.toJson()}).catchError((Object e) => debugPrint('[catalyst] could not save the zakat figures: $e'));
    });
  }

  static Object? _decode(String? s) {
    if (s == null) return null;
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  static List<String>? _parseHidden(Object? raw) =>
      raw is List ? raw.whereType<String>().where(_sectionIds.contains).toList() : null;

  // ---- money / mood (made offline, these wait in the outbox — see data/offline.dart)

  /// [offlineOk] false: fail without a connection instead of queueing (a bill
  /// payment also has to move the bill on, which needs the server).
  Future<Txn> addMoney(NewTxn t, {bool offlineOk = true}) async {
    final id = uuidV4();
    Txn c;
    try {
      c = await Repo.addTransaction(t, id: id);
    } catch (e) {
      if (!offlineOk || !isOffline(e)) rethrow;
      c = _localTxn(id, t.toRow());
      await Outbox.instance.add(OutboxOp('addTxn', id, t.toRow()));
      _savedOffline();
    }
    final before = transactions;
    transactions = [c, ...transactions]..sort(newestFirst);
    notifyListeners();
    if (c.kind == Kind.expense) {
      checkBudgets(before);
      unawaited(checkMoodSpend());
    }
    return c;
  }

  /// Budget alerts: when an expense takes a budget past 80% or 100% this month —
  /// each level once per budget per month (this device).
  Future<void> checkBudgets(List<Txn> before) async {
    if (!reminders.budgets || budgets.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'budget-alerts:${toDateKey(DateTime.now()).substring(0, 7)}';
    final seen = prefs.getStringList(key) ?? [];
    for (final b in budgets) {
      final was = budgetUse(b, before).ratio;
      final now = budgetUse(b, transactions);
      final level = now.ratio >= 1 ? 100 : now.ratio >= 0.8 ? 80 : 0;
      final id = '${b.id}:$level';
      if (level == 0 || was >= level / 100 || seen.contains(id)) continue;
      seen.add(id);
      final args = {'name': tr(b.categoryName), 'spent': formatCurrency(now.spent), 'limit': formatCurrency(b.amount)};
      notices.add(level == 100
          ? tr('{name} budget is used up: {spent} of {limit} this month.', args)
          : tr('{name} budget is {percent}% used: {spent} of {limit}.', {...args, 'percent': (now.ratio * 100).round()}));
    }
    await prefs.setStringList(key, seen);
  }

  /// Saves new values for a transaction. Every total (ledger, dashboard, calendar,
  /// budgets, savings) is computed from [transactions], so they all follow.
  Future<void> editMoney(String id, NewTxn t) async {
    final was = transactions.where((x) => x.id == id).firstOrNull;
    Txn c;
    if (Outbox.instance.hasUnsent(id)) {
      // Not on the server yet: change the queued entry itself.
      await Outbox.instance.edit(id, t.toRow());
      c = _localTxn(id, t.toRow(), was: was);
    } else {
      try {
        c = await db.updateTransaction(id, t);
      } catch (e) {
        if (!isOffline(e)) rethrow;
        await Outbox.instance.edit(id, t.toRow());
        c = _localTxn(id, t.toRow(), was: was);
        _savedOffline();
      }
    }
    final before = transactions;
    transactions = [for (final x in transactions) x.id == id ? c : x]..sort(newestFirst);
    notifyListeners();
    if (c.kind == Kind.expense) checkBudgets(before);
    // A bought item's price follows its expense.
    final ticket = c.kind == Kind.expense && c.ticketId != null ? tickets.where((x) => x.id == c.ticketId).firstOrNull : null;
    if (ticket != null && (ticket.amount ?? 0) != c.amount) {
      final amount = c.amount > 0 ? c.amount : null;
      try {
        await db.updateTicket(ticket.id, {'amount': amount});
        tickets = [
          for (final x in tickets)
            x.id == ticket.id ? x.edited(title: x.title, description: x.description, priority: x.priority, dueOn: x.dueOn, amount: amount) : x,
        ];
        notifyListeners();
      } catch (e) {
        debugPrint('[catalyst] could not update the bought item\'s price: $e');
      }
    }
  }

  Future<void> removeMoney(String id) async {
    if (Outbox.instance.hasUnsent(id)) {
      await Outbox.instance.delete(id);
    } else {
      try {
        await db.deleteTransaction(id);
      } catch (e) {
        if (!isOffline(e)) rethrow;
        await Outbox.instance.delete(id);
        _savedOffline();
      }
    }
    transactions = transactions.where((t) => t.id != id).toList();
    notifyListeners();
  }

  Future<void> saveMood({required int mood, required String note, required List<String> tags, required String loggedOn, required String loggedAt}) async {
    final id = uuidV4();
    MoodLog s;
    try {
      s = await Repo.addMood(mood: mood, note: note, tags: tags, loggedOn: loggedOn, loggedAt: loggedAt, id: id);
    } catch (e) {
      if (!isOffline(e)) rethrow;
      final row = {'mood': mood, 'note': note, 'tags': tags, 'logged_on': loggedOn, 'logged_at': loggedAt};
      s = MoodLog.fromRow({...row, 'id': id, 'created_at': _nowIso()});
      await Outbox.instance.add(OutboxOp('addMood', id, row));
      _savedOffline();
    }
    moods = [s, ...moods]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    notifyListeners();
    if (mood <= 2) unawaited(checkMoodSpend());
  }

  /// New values for a logged mood (the Mood log). Offline, it waits in the outbox.
  Future<void> editMood(String id, {required int mood, required String note, required List<String> tags, required String loggedOn, required String loggedAt}) async {
    final row = {'mood': mood, 'note': note, 'tags': tags, 'logged_on': loggedOn, 'logged_at': loggedAt};
    final was = moods.where((m) => m.id == id).firstOrNull;
    MoodLog local() => MoodLog.fromRow({...row, 'id': id, 'created_at': was?.createdAt ?? _nowIso()});
    MoodLog s;
    if (Outbox.instance.hasUnsent(id)) {
      await Outbox.instance.editMood(id, row);
      s = local();
    } else {
      try {
        s = await Repo.updateMood(id, row);
      } catch (e) {
        if (!isOffline(e)) rethrow;
        await Outbox.instance.editMood(id, row);
        s = local();
        _savedOffline();
      }
    }
    moods = [for (final m in moods) m.id == id ? s : m]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    notifyListeners();
  }

  Future<void> removeMood(String id) async {
    if (Outbox.instance.hasUnsent(id)) {
      await Outbox.instance.deleteMood(id);
    } else {
      try {
        await Repo.deleteMood(id);
      } catch (e) {
        if (!isOffline(e)) rethrow;
        await Outbox.instance.deleteMood(id);
        _savedOffline();
      }
    }
    moods = moods.where((m) => m.id != id).toList();
    notifyListeners();
  }

  List<MoodLog> moodsForDate(String key) =>
      moods.where((m) => m.loggedOn == key).toList()..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));

  // ---- categories
  Future<Category> createCategory({required String name, required Kind kind, required String color, required int sort, String? icon}) async {
    final x = await Repo.addCategory(name: name, kind: kind, color: color, sort: sort, icon: icon);
    categories = orderCategories([...categories, x]);
    notifyListeners();
    return x;
  }

  /// [clearIcon]: back to the icon picked from the name.
  Future<void> editCategory(String id, {String? name, String? color, String? icon, bool clearIcon = false}) async {
    await Repo.updateCategory(id, name: name, color: color, icon: icon, clearIcon: clearIcon);
    categories = [
      for (final c in categories) c.id == id ? c.copyWith(name: name, color: color, icon: icon, clearIcon: clearIcon) : c,
    ];
    notifyListeners();
  }

  /// One kind's categories in a new order ([ids], top first) — the entry screen
  /// lists them the same way. Shown at once; put back if the database refuses.
  Future<void> reorderCategories(List<String> ids) async {
    final before = categories;
    final sortOf = {for (final (i, id) in ids.indexed) id: i};
    final changed = [for (final c in before) if (sortOf[c.id] case final s? when s != c.sort) (c.id, s)];
    if (changed.isEmpty) return;
    categories = orderCategories([for (final c in before) c.copyWith(sort: sortOf[c.id])]);
    notifyListeners();
    try {
      await Future.wait([for (final (id, s) in changed) Repo.updateCategory(id, sort: s)]);
    } catch (e) {
      categories = before;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeCategory(String id) async {
    await Repo.deleteCategory(id);
    categories = categories.where((c) => c.id != id).toList();
    notifyListeners();
  }

  // ---- budgets
  Future<void> createBudget(Category cat, double amount) async {
    final x = await Repo.addBudget(categoryId: cat.id, categoryName: cat.name, amount: amount);
    budgets = [...budgets, x];
    notifyListeners();
  }

  Future<void> editBudget(String id, double amount) async {
    await Repo.updateBudget(id, amount);
    budgets = [for (final b in budgets) b.id == id ? b.copyWith(amount: amount) : b];
    notifyListeners();
  }

  Future<void> removeBudget(String id) async {
    await Repo.deleteBudget(id);
    budgets = budgets.where((b) => b.id != id).toList();
    notifyListeners();
  }

  // ---- goals
  Future<void> createGoal(String title, double target, String? dueOn) async {
    final x = await Repo.addGoal(title: title, target: target, dueOn: dueOn);
    goals = [...goals, x];
    notifyListeners();
  }

  Future<void> addToGoal(Goal g, double amount) async {
    final saved = (g.savedAmount + amount).clamp(0, double.infinity).toDouble();
    await Repo.updateGoalSaved(g.id, saved);
    goals = [for (final x in goals) x.id == g.id ? x.copyWith(savedAmount: saved) : x];
    notifyListeners();
  }

  Future<void> removeGoal(String id) async {
    await Repo.deleteGoal(id);
    goals = goals.where((g) => g.id != id).toList();
    notifyListeners();
  }

  // ---- bills
  Future<void> createBill(String name, double amount, String dueOn, String recurrence, {String? categoryId, String? walletId}) async {
    final x = await db.addBill(
      name: name,
      amount: amount,
      dueOn: dueOn,
      recurrence: recurrence,
      categoryId: walletsReady ? categoryId : null,
      walletId: walletsReady ? walletId : null,
    );
    bills = [...bills, x]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    notifyListeners();
  }

  Future<void> toggleBillPaid(Bill b) async {
    await db.setBillPaid(b.id, !b.isPaid);
    bills = [for (final x in bills) x.id == b.id ? x.copyWith(isPaid: !b.isPaid) : x];
    notifyListeners();
  }

  Future<void> removeBill(String id) async {
    await db.deleteBill(id);
    bills = bills.where((b) => b.id != id).toList();
    notifyListeners();
  }

  // ---- bills: paying logs the expense; a repeating bill moves to its next due date
  Future<BillPayment> payBill(String id) async {
    final bill = bills.where((b) => b.id == id).firstOrNull;
    if (bill == null) throw Exception(tr('That bill no longer exists.'));
    final cat = billCategory(bill, categories);
    final today = toDateKey(DateTime.now());
    final txn = await addMoney(
      NewTxn(
        kind: Kind.expense,
        amount: bill.amount,
        categoryId: cat?.id,
        categoryName: cat?.name ?? 'Other',
        note: bill.name,
        occurredOn: today,
        occurredAt: combineDateTime(today, nowTime()),
        walletId: walletsReady ? bill.walletId ?? defaultWallet(wallets)?.id : null,
      ),
      offlineOk: false,
    );
    final next = nextDue(bill.dueOn, bill.recurrence);
    final patch = <String, dynamic>{
      'due_on': ?next,
      'is_paid': next == null,
      if (walletsReady) 'last_paid_txn': txn.id,
    };
    await db.updateBill(id, patch);
    bills = [
      for (final b in bills)
        b.id == id ? b.copyWith(dueOn: next, isPaid: next == null, lastPaidTxn: walletsReady ? txn.id : null) : b,
    ]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    notifyListeners();
    return (billId: id, txnId: txn.id, dueOn: bill.dueOn, isPaid: bill.isPaid, lastPaidTxn: bill.lastPaidTxn);
  }

  /// Takes a payment back: removes its expense and puts the bill as it was.
  Future<void> undoBillPayment(BillPayment p) async {
    await db.updateBill(p.billId, {'due_on': p.dueOn, 'is_paid': p.isPaid, if (walletsReady) 'last_paid_txn': p.lastPaidTxn});
    bills = [
      for (final b in bills)
        b.id == p.billId ? b.copyWith(dueOn: p.dueOn, isPaid: p.isPaid, lastPaidTxn: p.lastPaidTxn, clearLastPaid: p.lastPaidTxn == null) : b,
    ]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    notifyListeners();
    await removeMoney(p.txnId);
  }

  /// A paid one-off bill back to unpaid, optionally taking its expense off the ledger.
  Future<void> unpayBill(String id, {bool removeExpense = true}) async {
    final bill = bills.where((b) => b.id == id).firstOrNull;
    if (bill == null) return;
    await db.updateBill(id, {'is_paid': false, if (walletsReady && bill.lastPaidTxn != null) 'last_paid_txn': null});
    bills = [for (final b in bills) b.id == id ? b.copyWith(isPaid: false, clearLastPaid: true) : b];
    notifyListeners();
    if (removeExpense && bill.lastPaidTxn != null) await removeMoney(bill.lastPaidTxn!);
  }

  /// Saves a bill's editable fields.
  Future<void> editBill(Bill b) async {
    await db.updateBill(b.id, {
      'name': b.name,
      'amount': b.amount,
      'due_on': b.dueOn,
      'recurrence': b.recurrence,
      if (walletsReady) 'category_id': b.categoryId,
      if (walletsReady) 'wallet_id': b.walletId,
    });
    bills = [for (final x in bills) x.id == b.id ? b : x]..sort((a, c) => a.dueOn.compareTo(c.dueOn));
    notifyListeners();
  }

  // ---- recurring income and expenses: each due date is logged by itself
  bool _running = false;

  /// Log every date that's come due (whoever logs a date first, it's in the
  /// ledger once), move each rule on, and say what was added. The phone was told
  /// at each one's time already (Notifications schedules them); this catches up.
  Future<void> runRecurring() async {
    if (_running || !recurringReady || offline) return;
    _running = true;
    try {
      final now = DateTime.now();
      final today = toDateKey(now);
      final time = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final added = <Txn>[];
      var elsewhere = false;
      for (final rule in [...recurring]) {
        String? last;
        for (final date in dueDates(rule.schedule, nextOn: rule.nextOn, paused: rule.paused, today: today, now: time)) {
          final cat = ruleCategory(rule, categories);
          try {
            final t = await db.logRecurring(
              rule.id,
              date,
              NewTxn(
                kind: rule.kind,
                amount: rule.amount,
                categoryId: cat?.id,
                categoryName: cat?.name ?? 'Other',
                note: rule.name,
                occurredOn: date,
                occurredAt: combineDateTime(date, rule.schedule.time),
                walletId: walletsReady ? rule.walletId ?? defaultWallet(wallets)?.id : null,
              ),
            );
            if (t != null) {
              added.add(t);
            } else {
              elsewhere = true; // the web or the reminders job got there first
            }
            last = date;
          } catch (e) {
            debugPrint('[catalyst] could not log a recurring entry: $e');
            break;
          }
        }
        if (last == null) continue;
        final next = nextAfterLogged(rule.schedule, last);
        try {
          await db.advanceRecurring(rule.id, next);
        } catch (e) {
          debugPrint('[catalyst] could not move a recurring entry on: $e');
        }
        recurring = [for (final r in recurring) r.id == rule.id && next.compareTo(r.nextOn) > 0 ? r.copyWith(nextOn: next) : r];
      }
      if (added.isNotEmpty) {
        final before = transactions;
        transactions = [...added, ...transactions]..sort(newestFirst);
        if (added.any((t) => t.kind == Kind.expense)) checkBudgets(before);
        if (reminders.recurring) {
          String signed(Txn t) => formatCurrency(t.kind == Kind.income ? t.amount : -t.amount, sign: true);
          notices.add(added.length == 1
              ? tr('Added automatically: {name} {amount}', {'name': added.first.note, 'amount': signed(added.first)})
              : tr('{n} recurring entries added: {names}', {'n': added.length, 'names': {for (final t in added) t.note}.join(', ')}));
        }
      }
      notifyListeners();
      // Pick up what another device logged meanwhile.
      if (elsewhere) {
        try {
          transactions = await Repo.listTransactions();
          _applyOutbox();
          notifyListeners();
        } catch (_) {}
      }
    } finally {
      _running = false;
    }
  }

  static Future<String> _platformTimezone() async {
    try {
      final tz = await const MethodChannel('catalyst/widget').invokeMethod<String>('timezone');
      if (tz != null && tz.isNotEmpty) return tz;
    } catch (_) {}
    return 'Asia/Dhaka';
  }

  /// From its start date — a start in the past logs the dates since then too.
  Future<RecurringRule> createRecurring(RecurringInput r) async {
    final row = RecurringRule.fields(
      name: r.name,
      kind: r.kind,
      amount: r.amount,
      categoryId: r.categoryId,
      walletId: walletsReady ? r.walletId : null,
      schedule: r.schedule,
    );
    final x = await db.addRecurring({
      ...row,
      'next_on': firstNextOn(r.schedule, r.schedule.startOn),
      'tz': await deviceTimezone(),
      'paused': false,
    });
    recurring = [...recurring, x];
    notifyListeners();
    unawaited(runRecurring());
    return x;
  }

  /// Saves changes; a new schedule carries on from today.
  Future<void> editRecurring(String id, RecurringInput r) async {
    final was = recurring.where((x) => x.id == id).firstOrNull;
    if (was == null) return;
    final patch = RecurringRule.fields(
      name: r.name,
      kind: r.kind,
      amount: r.amount,
      categoryId: r.categoryId,
      walletId: walletsReady ? r.walletId : was.walletId,
      schedule: r.schedule,
    );
    var next = was.nextOn;
    var tz = was.tz;
    if (!r.schedule.sameAs(was.schedule)) {
      final today = toDateKey(DateTime.now());
      next = firstNextOn(r.schedule, today.compareTo(r.schedule.startOn) > 0 ? today : r.schedule.startOn);
      tz = await deviceTimezone();
      patch['next_on'] = next;
      patch['tz'] = tz;
    }
    await db.updateRecurring(id, patch);
    recurring = [
      for (final x in recurring)
        x.id == id
            ? RecurringRule(
                id: id,
                name: r.name,
                kind: r.kind,
                amount: r.amount,
                categoryId: r.categoryId,
                walletId: patch['wallet_id'] as String?,
                schedule: r.schedule,
                nextOn: next,
                paused: x.paused,
                tz: tz,
                createdAt: x.createdAt,
              )
            : x,
    ];
    notifyListeners();
    unawaited(runRecurring());
  }

  /// Paused rules log nothing; resuming carries on from today (missed dates stay missed).
  Future<void> pauseRecurring(String id, bool paused) async {
    final was = recurring.where((x) => x.id == id).firstOrNull;
    if (was == null) return;
    final patch = <String, dynamic>{'paused': paused};
    if (!paused) {
      final today = toDateKey(DateTime.now());
      patch['next_on'] = firstNextOn(was.schedule, today.compareTo(was.schedule.startOn) > 0 ? today : was.schedule.startOn);
    }
    await db.updateRecurring(id, patch);
    recurring = [for (final x in recurring) x.id == id ? x.copyWith(paused: paused, nextOn: patch['next_on'] as String?) : x];
    notifyListeners();
    if (!paused) unawaited(runRecurring());
  }

  /// The rule goes; entries it logged stay in the ledger.
  Future<void> removeRecurring(String id) async {
    await db.deleteRecurring(id);
    recurring = recurring.where((x) => x.id != id).toList();
    transactions = [for (final t in transactions) t.recurringId == id ? t.unlinked() : t];
    notifyListeners();
  }

  // ---- challenges
  Future<Challenge> createChallenge(Challenge c) async {
    final x = await db.addChallenge(c);
    challenges = [x, ...challenges];
    notifyListeners();
    return x;
  }

  Future<void> removeChallenge(String id) async {
    await db.deleteChallenge(id);
    challenges = challenges.where((c) => c.id != id).toList();
    notifyListeners();
  }

  // ---- alerts (each once, on this phone)
  /// A lot spent on a low day — once a day.
  Future<void> checkMoodSpend() async {
    if (!reminders.moodSpend) return;
    final today = toDateKey(DateTime.now());
    final alert = moodSpendAlert(transactions, moods, today);
    if (alert == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'mood-spend:$today';
    if (prefs.getBool(key) ?? false) return;
    await prefs.setBool(key, true);
    alerts.add(AppAlert(
      tr('Mood & money'),
      tr("You've spent {amount} today on a low day — about {ratio}× your usual.", {'amount': formatCurrency(alert.spent), 'ratio': alert.ratio}),
      target: 'challenges',
    ));
  }

  /// Streak milestones, and challenges won, missed or on their last day.
  Future<void> checkHabits() async {
    if (loading || (!reminders.streaks && !reminders.challenges)) return;
    final prefs = await SharedPreferences.getInstance();
    final today = toDateKey(DateTime.now());
    if (reminders.streaks) {
      final s = streakOf(loggedDays(transactions, moods), today);
      final m = streakMilestone(s.current);
      final seen = prefs.getString('streak-celebrated') ?? '';
      final before = seen.startsWith('${s.since}|') ? int.tryParse(seen.split('|').last) ?? 0 : 0;
      if (m > before) {
        await prefs.setString('streak-celebrated', '${s.since}|$m');
        // Only while it's fresh (reached today or yesterday) — not for an old streak on first look.
        if (s.current - m <= 1) {
          alerts.add(AppAlert(
            tr('{n}-day streak!', {'n': m}),
            tr("You've logged something every day for {n} days.", {'n': m}),
            target: 'challenges',
          ));
        }
      }
    }
    if (reminders.challenges && challenges.isNotEmpty) {
      final told = Map<String, String>.from(_decode(prefs.getString('challenge-notified')) as Map? ?? const {});
      var changed = false;
      for (final c in challenges) {
        final p = challengeProgress(c, transactions, moods, today);
        final say = switch (p.status) {
          ChallengeStatus.won => 'won',
          ChallengeStatus.lost => 'lost',
          ChallengeStatus.active when p.daysLeft == 1 => 'last',
          _ => '',
        };
        if (say.isEmpty || told[c.id] == say || (say == 'last' && told[c.id] != null)) continue;
        told[c.id] = say;
        changed = true;
        final title = challengeTitle(c, tr, formatCurrency);
        alerts.add(switch (say) {
          'won' => AppAlert(tr('Challenge done!'), tr('{title}. Well done!', {'title': title}), target: 'challenges'),
          'lost' => AppAlert(tr('Challenge missed'), tr('{title}. Try again?', {'title': title}), target: 'challenges'),
          _ => AppAlert(tr('Last day of your challenge'), title, target: 'challenges'),
        });
      }
      if (changed) await prefs.setString('challenge-notified', jsonEncode(told));
    }
  }

  // ---- wallets + transfers
  Future<Wallet> createWallet({required String name, required WalletKind kind, required String color, required double openingBalance}) async {
    final w = await db.addWallet(
      name: name,
      kind: kind,
      color: color,
      openingBalance: openingBalance,
      sort: wallets.fold<int>(-1, (m, x) => x.sort > m ? x.sort : m) + 1,
    );
    wallets = [...wallets, w]..sort((a, b) => a.sort.compareTo(b.sort));
    notifyListeners();
    return w;
  }

  Future<void> editWallet(String id, {String? name, WalletKind? kind, String? color, double? openingBalance, bool? archived}) async {
    await db.updateWallet(id, {
      'name': ?name,
      'kind': ?kind?.name,
      'color': ?color,
      'opening_balance': ?openingBalance,
      'archived': ?archived,
    });
    wallets = [
      for (final w in wallets)
        w.id == id ? w.copyWith(name: name, kind: kind, color: color, openingBalance: openingBalance, archived: archived) : w,
    ];
    notifyListeners();
  }

  /// Its entries move to the default wallet; its transfers go with it.
  Future<void> removeWallet(String id) async {
    await db.deleteWallet(id);
    wallets = wallets.where((w) => w.id != id).toList();
    transfers = transfers.where((t) => t.fromWallet != id && t.toWallet != id).toList();
    transactions = [for (final t in transactions) t.walletId == id ? t.withWallet(null) : t];
    notifyListeners();
  }

  /// A transfer between two wallets; a fee (a bKash cash-out, say) is logged as an expense.
  Future<void> createTransfer({
    required String fromWallet,
    required String toWallet,
    required double amount,
    required String note,
    required String occurredOn,
    required String occurredAt,
    double fee = 0,
  }) async {
    final t = await db.addTransfer(
      fromWallet: fromWallet,
      toWallet: toWallet,
      amount: amount,
      note: note,
      occurredOn: occurredOn,
      occurredAt: occurredAt,
    );
    transfers = [t, ...transfers]..sort((a, b) => b.occurredOn.compareTo(a.occurredOn));
    notifyListeners();
    if (fee > 0) {
      final from = wallets.where((w) => w.id == fromWallet).firstOrNull;
      final cat = categories.where((c) => c.kind == Kind.expense && RegExp(r'^(fees?|charges?)$', caseSensitive: false).hasMatch(c.name)).firstOrNull ??
          categories.where((c) => c.kind == Kind.expense && c.name.toLowerCase() == 'other').firstOrNull;
      await addMoney(NewTxn(
        kind: Kind.expense,
        amount: (fee * 100).roundToDouble() / 100,
        categoryId: cat?.id,
        categoryName: cat?.name ?? 'Other',
        note: '${from?.name ?? 'Transfer'} fee',
        occurredOn: occurredOn,
        occurredAt: occurredAt,
        walletId: fromWallet,
      ));
    }
  }

  Future<void> removeTransfer(String id) async {
    await db.deleteTransfer(id);
    transfers = transfers.where((t) => t.id != id).toList();
    notifyListeners();
  }

  // ---- dhar / baki
  Future<Debt> createDebt({
    required String person,
    required DebtDirection direction,
    required double amount,
    required String note,
    required String? walletId,
    required String occurredOn,
    required String? dueOn,
  }) async {
    final d = await db.addDebt(
      person: person,
      direction: direction,
      amount: amount,
      note: note,
      walletId: walletId,
      occurredOn: occurredOn,
      dueOn: dueOn,
    );
    debts = [d, ...debts];
    notifyListeners();
    return d;
  }

  /// A dhar record changed: who, which way, how much, when, the wallet or the note.
  Future<void> editDebt(
    String id, {
    required String person,
    required DebtDirection direction,
    required double amount,
    required String note,
    required String? walletId,
    required String occurredOn,
    required String? dueOn,
  }) async {
    final was = debts.where((d) => d.id == id).firstOrNull;
    final paidOffBefore = was != null && debtRemaining(was, debtPayments) <= 0;
    await db.updateDebt(id, {
      'person': person,
      'direction': direction.name,
      'amount': amount,
      'note': note,
      'wallet_id': walletId,
      'occurred_on': occurredOn,
      'due_on': dueOn,
    });
    debts = [
      for (final d in debts)
        d.id == id
            ? d.copyWith(
                person: person,
                direction: direction,
                amount: amount,
                note: note,
                walletId: () => walletId,
                occurredOn: occurredOn,
                dueOn: () => dueOn,
              )
            : d
    ];
    notifyListeners();
    // Owing nothing after the change closes it; owing again reopens one that had
    // been paid off (a written-off debt stays closed).
    final now = debts.where((d) => d.id == id).firstOrNull;
    if (now == null) return;
    final left = debtRemaining(now, debtPayments);
    if (!now.closed && left <= 0) {
      await setDebtClosed(id, true);
    } else if (now.closed && left > 0 && paidOffBefore) {
      await setDebtClosed(id, false);
    }
  }

  /// Settled or written off (closed), or reopened.
  Future<void> setDebtClosed(String id, bool closed) async {
    await db.updateDebt(id, {'closed': closed});
    debts = [for (final d in debts) d.id == id ? d.copyWith(closed: closed) : d];
    notifyListeners();
  }

  /// Its payments go with it.
  Future<void> removeDebt(String id) async {
    await db.deleteDebt(id);
    debts = debts.where((d) => d.id != id).toList();
    debtPayments = debtPayments.where((p) => p.debtId != id).toList();
    notifyListeners();
  }

  /// A part (or full) payment; a debt that's paid off closes itself.
  Future<void> recordDebtPayment({required String debtId, required double amount, required String? walletId, required String paidOn}) async {
    final p = await db.addDebtPayment(debtId: debtId, amount: amount, walletId: walletId, paidOn: paidOn);
    debtPayments = [...debtPayments, p];
    notifyListeners();
    final debt = debts.where((d) => d.id == debtId).firstOrNull;
    if (debt != null && !debt.closed && debtRemaining(debt, debtPayments) <= 0) await setDebtClosed(debtId, true);
  }

  /// New amount, date or wallet for a payment; the debt closes or reopens to match.
  Future<void> editDebtPayment(String id, {required double amount, required String paidOn, required String? walletId}) async {
    final before = debtPayments;
    final pay = before.where((p) => p.id == id).firstOrNull;
    if (pay == null) return;
    await db.updateDebtPayment(id, {'amount': amount, 'paid_on': paidOn, 'wallet_id': walletId});
    debtPayments = [
      for (final p in before)
        p.id == id
            ? DebtPayment(id: p.id, debtId: p.debtId, amount: amount, walletId: walletId, paidOn: paidOn, note: p.note, createdAt: p.createdAt)
            : p,
    ];
    notifyListeners();
    final debt = debts.where((d) => d.id == pay.debtId).firstOrNull;
    if (debt == null) return;
    final left = debtRemaining(debt, debtPayments);
    if (!debt.closed && left <= 0) {
      await setDebtClosed(debt.id, true);
    } else if (debt.closed && left > 0 && debtRemaining(debt, before) <= 0) {
      // It was closed by being paid off (not written off): owing again reopens it.
      await setDebtClosed(debt.id, false);
    }
  }

  /// Taking a payment back reopens a debt it had closed.
  Future<void> removeDebtPayment(String id) async {
    final pay = debtPayments.where((p) => p.id == id).firstOrNull;
    await db.deleteDebtPayment(id);
    debtPayments = debtPayments.where((p) => p.id != id).toList();
    notifyListeners();
    final debt = pay == null ? null : debts.where((d) => d.id == pay.debtId).firstOrNull;
    if (debt != null && debt.closed && debtRemaining(debt, debtPayments) > 0) await setDebtClosed(debt.id, false);
  }

  // ---- journal
  Future<void> createJournal({required String entryOn, required int? mood, required String title, required String body}) async {
    final x = await Repo.addJournal(entryOn: entryOn, mood: mood, title: title, body: body);
    journal = [x, ...journal]..sort((a, b) => b.entryOn.compareTo(a.entryOn));
    notifyListeners();
  }

  Future<void> removeJournal(String id) async {
    await Repo.deleteJournal(id);
    journal = journal.where((j) => j.id != id).toList();
    notifyListeners();
  }

  // ---- activities
  Future<void> createActivity(String name, String color) async {
    final x = await Repo.addActivity(name: name, color: color, sort: activities.length);
    activities = [...activities, x];
    notifyListeners();
  }

  Future<void> removeActivity(String id) async {
    await Repo.deleteActivity(id);
    activities = activities.where((a) => a.id != id).toList();
    activityLogs = activityLogs.where((l) => l.activityId != id).toList();
    notifyListeners();
  }

  Future<void> toggleActivity(String activityId, String dateKey) async {
    final existing = activityLogs.where((l) => l.activityId == activityId && l.loggedOn == dateKey).firstOrNull;
    if (existing != null) {
      await Repo.deleteActivityLog(existing.id);
      activityLogs = activityLogs.where((l) => l.id != existing.id).toList();
    } else {
      final x = await Repo.addActivityLog(activityId, dateKey);
      activityLogs = [...activityLogs, x];
    }
    notifyListeners();
  }

  // ---- boards (to-do + to-buy): a new board starts with its kind's default columns
  List<BoardColumn> columnsOf(String boardId) =>
      boardColumns.where((c) => c.boardId == boardId).toList()..sort((a, b) => a.sort.compareTo(b.sort));

  List<Ticket> ticketsIn(String columnId) => tickets.where((t) => t.columnId == columnId).toList()..sort(byTicketOrder);

  /// The board on screen for [kind]: the one last opened, else the first.
  Board? boardOf(BoardKind kind) {
    final mine = boards.where((b) => b.kind == kind);
    return mine.where((b) => b.id == selectedBoards[kind]).firstOrNull ?? mine.firstOrNull;
  }

  void selectBoard(BoardKind kind, String id) {
    selectedBoards[kind] = id;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('board:${kind.name}', id));
  }

  Future<Board> createBoard(String name, BoardKind kind) async {
    final board = await Repo.addBoard(name: name, kind: kind, sort: boards.length);
    boards = [...boards, board];
    notifyListeners();
    try {
      // Named in the app's language (they're the board's own columns from then on).
      final cols = await Repo.addBoardColumns(board.id, [for (final (i, n) in defaultBoardColumns[kind]!.indexed) (tr(n), i)]);
      boardColumns = [...boardColumns, ...cols];
      notifyListeners();
    } catch (e) {
      // The board still works — its columns can be added by hand.
      debugPrint('[catalyst] could not add the new board\'s columns: $e');
    }
    return board;
  }

  Future<void> renameBoard(String id, String name) async {
    await Repo.renameBoard(id, name);
    boards = [for (final b in boards) b.id == id ? b.copyWith(name: name) : b];
    notifyListeners();
  }

  Future<void> removeBoard(String id) async {
    await Repo.deleteBoard(id);
    boards = boards.where((b) => b.id != id).toList();
    boardColumns = boardColumns.where((c) => c.boardId != id).toList();
    tickets = tickets.where((t) => t.boardId != id).toList();
    notifyListeners();
  }

  Future<void> createColumn(String boardId, String name) async {
    final last = columnsOf(boardId).fold<int>(-1, (m, c) => c.sort > m ? c.sort : m);
    final cols = await Repo.addBoardColumns(boardId, [(name, last + 1)]);
    boardColumns = [...boardColumns, ...cols];
    notifyListeners();
  }

  Future<void> renameColumn(String id, String name) async {
    await Repo.updateBoardColumn(id, name: name);
    boardColumns = [for (final c in boardColumns) c.id == id ? c.copyWith(name: name) : c];
    notifyListeners();
  }

  Future<void> moveColumn(String id, int dir) async {
    final col = boardColumns.where((c) => c.id == id).firstOrNull;
    if (col == null) return;
    final cols = columnsOf(col.boardId);
    final i = cols.indexWhere((c) => c.id == id);
    if (i + dir < 0 || i + dir >= cols.length) return;
    await placeColumn(id, i + dir);
  }

  /// Puts column [id] at [index] among its board's columns (renumbering them all).
  Future<void> placeColumn(String id, int index) async {
    final col = boardColumns.where((c) => c.id == id).firstOrNull;
    if (col == null) return;
    final cols = columnsOf(col.boardId);
    final from = cols.indexWhere((c) => c.id == id);
    final to = index.clamp(0, cols.length - 1);
    if (from == to) return;
    final order = [...cols]
      ..removeAt(from)
      ..insert(to, col);
    // Renumber the whole board so equal or gapped sorts can't block the move.
    final changes = {for (final (k, c) in order.indexed) if (c.sort != k) c.id: k};
    // Optimistic: the column stays where it was dropped while the writes go out.
    final before = boardColumns;
    boardColumns = [for (final c in boardColumns) changes.containsKey(c.id) ? c.copyWith(sort: changes[c.id]) : c];
    notifyListeners();
    try {
      await Future.wait([for (final e in changes.entries) Repo.updateBoardColumn(e.key, sort: e.value)]);
    } catch (_) {
      // Put the board back the way the database has it, then let the caller say so.
      try {
        boardColumns = await Repo.listBoardColumns();
      } catch (_) {
        boardColumns = before;
      }
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeColumn(String id) async {
    await Repo.deleteBoardColumn(id);
    boardColumns = boardColumns.where((c) => c.id != id).toList();
    tickets = tickets.where((t) => t.columnId != id).toList();
    notifyListeners();
  }

  Future<Ticket> createTicket(String columnId, String title) async {
    final col = boardColumns.where((c) => c.id == columnId).firstOrNull;
    if (col == null) throw Exception(tr('That column no longer exists.'));
    final inBoard = tickets.where((t) => t.boardId == col.boardId);
    final lastSort = inBoard.where((t) => t.columnId == columnId).fold<double>(0, (m, t) => t.sort > m ? t.sort : m);
    final t = await db.addTicket({
      'board_id': col.boardId,
      'column_id': columnId,
      'number': inBoard.fold<int>(0, (m, x) => x.number > m ? x.number : m) + 1,
      'title': title,
      'sort': lastSort + sortStep, // new tickets join the bottom of the column
    });
    tickets = [...tickets, t];
    notifyListeners();
    // Added straight to Bought: it's bought.
    if (columnId == boughtColumn(col.boardId)) await _logBought(t);
    return t;
  }

  /// Saves a ticket's editable fields (title, notes, priority, due date, price).
  Future<void> saveTicket(Ticket t) async {
    await db.updateTicket(t.id, {
      'title': t.title,
      'description': t.description,
      'priority': t.priority.name,
      'due_on': t.dueOn,
      'amount': t.amount,
    });
    final was = tickets.where((x) => x.id == t.id).firstOrNull;
    tickets = [
      for (final x in tickets)
        x.id == t.id
            ? x.edited(title: t.title, description: t.description, priority: t.priority, dueOn: t.dueOn, amount: t.amount)
            : x,
    ];
    notifyListeners();
    // Its expense follows: a new price, and a new title while the note still says the old one.
    final expense = expenseOfTicket(t.id);
    if (expense == null || was == null) return;
    final amount = t.amount ?? 0;
    final note = expense.note == was.title ? t.title : expense.note;
    if (amount != expense.amount || note != expense.note) await editMoney(expense.id, expense.edited(amount: amount, note: note));
  }

  /// Puts a ticket in [columnId] where it sits in [order] (that column's ids, top to
  /// bottom). On a to-buy list, into Bought logs today's expense. (Back out of it,
  /// the boards screen asks about that expense first: placeAsking.)
  Future<void> placeTicket(String id, String columnId, List<String> order) async {
    final i = order.indexOf(id);
    if (i < 0) return;
    final was = tickets.where((t) => t.id == id).firstOrNull;
    final sortOf = {for (final t in tickets) t.id: t.sort};
    final between = sortBetween(i > 0 ? sortOf[order[i - 1]] : null, i < order.length - 1 ? sortOf[order[i + 1]] : null);
    // Usually one row changes; when neighbours are too close, renumber the column.
    final moves = between == null ? {for (final (k, tid) in order.indexed) tid: (k + 1) * sortStep} : {id: between};
    // Optimistic: the card stays where it was dropped while the write goes out.
    tickets = [
      for (final t in tickets)
        moves.containsKey(t.id) ? t.moved(t.id == id ? columnId : t.columnId, moves[t.id]!) : t,
    ];
    notifyListeners();
    try {
      await Future.wait([
        for (final e in moves.entries)
          db.updateTicket(e.key, {'sort': e.value, if (e.key == id) 'column_id': columnId}),
      ]);
    } catch (e) {
      debugPrint('[catalyst] could not move the ticket: $e');
      // Put the board back the way the database has it.
      tickets = await _safe(Repo.listTickets, tickets, 'tickets');
      notifyListeners();
      rethrow;
    }
    if (was != null && was.columnId != columnId && columnId == boughtColumn(was.boardId)) await _logBought(was);
  }

  // ---- to-buy items and their expenses

  /// Where an item on [boardId] counts as bought: a to-buy list's last column, the one
  /// its cards are struck through in. Null for to-do boards and one-column lists.
  String? boughtColumn(String boardId) {
    if (boards.where((b) => b.id == boardId).firstOrNull?.kind != BoardKind.shopping) return null;
    final cols = columnsOf(boardId);
    return cols.length > 1 ? cols.last.id : null;
  }

  Txn? expenseOfTicket(String ticketId) => transactions.where((t) => t.ticketId == ticketId).firstOrNull;

  /// The expense to ask about before [ticketId] moves to [columnId]: only when a
  /// bought item is on its way back, and null when there's nothing to ask.
  Txn? expenseLeaving(String ticketId, String columnId) {
    final t = tickets.where((x) => x.id == ticketId).firstOrNull;
    if (t == null || t.columnId == columnId || columnId == boughtColumn(t.boardId)) return null;
    return expenseOfTicket(ticketId);
  }

  /// Expenses still waiting for a price, newest first.
  List<Txn> get needPrice => transactions.where(needsPrice).toList();

  /// A to-buy item went to Bought: it joins today's expenses — at its price, or with
  /// none yet and a nudge to add it. Once per item, whichever device gets there first.
  Future<void> _logBought(Ticket t) async {
    if (expenseOfTicket(t.id) != null) return;
    final list = boards.where((b) => b.id == t.boardId).firstOrNull;
    final cat = boughtCategory(list?.name ?? '', categories);
    final today = toDateKey(DateTime.now());
    final price = t.amount ?? 0;
    Txn? entry;
    try {
      entry = await db.logBought(
        t.id,
        NewTxn(
          kind: Kind.expense,
          amount: price,
          categoryId: cat?.id,
          categoryName: cat?.name ?? 'Other',
          note: t.title,
          occurredOn: today,
          occurredAt: combineDateTime(today, nowTime()),
          walletId: walletsReady ? defaultWallet(wallets)?.id : null,
        ),
      );
    } catch (e) {
      debugPrint('[catalyst] could not log the bought item: $e');
      // Before the database update (db/supabase.sql) Bought is still just a column.
      if (!'$e'.contains('ticket_id')) notices.add(tr("{name} is marked as bought, but couldn't be added to your expenses.", {'name': t.title}));
      return;
    }
    if (entry == null) {
      // Another device logged it first: pick that up.
      transactions = await _safe(Repo.listTransactions, transactions, 'transactions');
      notifyListeners();
      return;
    }
    final before = transactions;
    transactions = [entry, ...transactions]..sort(newestFirst);
    notifyListeners();
    unawaited(checkBudgets(before));
    unawaited(checkMoodSpend());
    if (price > 0) {
      notices.add(tr("{name} added to today's expenses — {amount}.", {'name': t.title, 'amount': formatCurrency(price)}));
    } else if (reminders.prices) {
      alerts.add(AppAlert(tr('Add a price'), tr("{name} added to today's expenses with no price yet.", {'name': t.title}), target: 'prices'));
    } else {
      notices.add(tr("{name} added to today's expenses with no price yet.", {'name': t.title}));
    }
  }

  /// "Keep expense": it stays in the ledger as an ordinary entry, and buying the item
  /// again logs a new one.
  Future<void> unlinkExpense(String id) async {
    await db.unlinkTicket(id);
    transactions = [for (final t in transactions) t.id == id ? t.withoutTicket() : t];
    notifyListeners();
  }

  /// Prices for expenses logged without one; each bought item's price follows.
  Future<void> setPrices(List<(String, double)> prices) async {
    for (final (id, amount) in prices) {
      final t = transactions.where((x) => x.id == id).firstOrNull;
      if (t != null) await editMoney(id, t.edited(amount: amount));
    }
  }

  Future<void> removeTicket(String id) async {
    await Repo.deleteTicket(id);
    tickets = tickets.where((t) => t.id != id).toList();
    notifyListeners();
  }

  /// Adds a batch (a scanned list) to [boardId] in one insert — see [newTicketRows].
  Future<List<Ticket>> createTickets(String boardId, List<NewTicket> drafts) async {
    if (drafts.isEmpty) return [];
    final made = await db.addTickets(newTicketRows(boardId, drafts, tickets));
    tickets = [...tickets, ...made];
    notifyListeners();
    return made;
  }

  Future<void> removeTickets(List<String> ids) async {
    if (ids.isEmpty) return;
    await Repo.deleteTickets(ids);
    final gone = ids.toSet();
    tickets = tickets.where((t) => !gone.contains(t.id)).toList();
    notifyListeners();
  }
}
