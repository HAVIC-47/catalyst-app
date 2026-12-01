// Money rules shared by the screens — the web's src/lib/money.ts: wallet balances,
// what's left on a debt, when a bill is due next and what paying it is logged as,
// and how much of a budget is used.
import '../models.dart';
import 'format.dart';
import 'i18n.dart';

double _cents(double n) => (n * 100).roundToDouble() / 100;

/// Entries and debts without a wallet belong to this one: the first that isn't archived.
Wallet? defaultWallet(List<Wallet> wallets) {
  final live = wallets.where((w) => !w.archived).toList()..sort((a, b) => a.sort.compareTo(b.sort));
  return live.firstOrNull ?? wallets.firstOrNull;
}

/// The wallet a scanned memo or screenshot was paid from or into, by what the
/// reader saw on it ("bkash", "nagad", "rocket", "upay", "bank", "card" or
/// "cash"): the wallet with that name, or of that kind. Null when nothing fits
/// (the web's walletForPayment).
Wallet? walletForPayment(String? paid, List<Wallet> wallets) {
  if (paid == null || paid.isEmpty) return null;
  final live = wallets.where((w) => !w.archived).toList();
  Wallet? named(String re) => live.where((w) => RegExp(re, caseSensitive: false).hasMatch(w.name)).firstOrNull;
  Wallet? ofKind(WalletKind k) => live.where((w) => w.kind == k).firstOrNull;
  return switch (paid) {
    'bkash' => named(r'b\s*-?\s*kash|বিকাশ'),
    'nagad' => named(r'nagad|নগদ'),
    'rocket' => named(r'rocket|dbbl|dutch.?bangla|রকেট'),
    'upay' => named(r'upay|উপায়'),
    'card' => ofKind(WalletKind.card) ?? named(r'card|visa|master|amex|কার্ড') ?? ofKind(WalletKind.bank),
    'bank' => ofKind(WalletKind.bank) ?? named(r'bank|ব্যাংক'),
    'cash' => ofKind(WalletKind.cash) ?? named(r'cash|নগদ টাকা|ক্যাশ'),
    _ => null,
  };
}

/// The wallet an entry counts in: its own, else the default one (older entries
/// and entries whose wallet was deleted). Null when there are no wallets.
Wallet? Function(Txn) walletNamer(List<Wallet> wallets) {
  final byId = {for (final w in wallets) w.id: w};
  final fallback = defaultWallet(wallets);
  return (t) => byId[t.walletId] ?? fallback;
}

/// Each wallet's balance: opening balance + income − expenses, ± transfers, ± dhar
/// (lending takes money out, getting it back puts it in; borrowing the reverse).
/// Savings entries stay in the savings pool — move money with a transfer instead.
Map<String, double> walletBalances(
  List<Wallet> wallets,
  List<Txn> transactions,
  List<Transfer> transfers,
  List<Debt> debts,
  List<DebtPayment> payments,
) {
  final fallback = defaultWallet(wallets)?.id;
  final out = {for (final w in wallets) w.id: w.openingBalance};
  void add(String? id, double amount) {
    final key = id != null && out.containsKey(id) ? id : fallback;
    if (key != null) out[key] = (out[key] ?? 0) + amount;
  }

  for (final t in transactions) {
    if (t.kind == Kind.income) add(t.walletId, t.amount);
    if (t.kind == Kind.expense) add(t.walletId, -t.amount);
  }
  for (final t in transfers) {
    add(t.fromWallet, -t.amount);
    add(t.toWallet, t.amount);
  }
  final byId = {for (final d in debts) d.id: d};
  for (final d in debts) {
    add(d.walletId, d.lent ? -d.amount : d.amount);
  }
  for (final p in payments) {
    final d = byId[p.debtId];
    if (d != null) add(p.walletId, d.lent ? p.amount : -p.amount);
  }
  return {for (final e in out.entries) e.key: _cents(e.value)};
}

/// What's still owed on a debt (never below zero).
double debtRemaining(Debt debt, List<DebtPayment> payments) {
  final paid = payments.where((p) => p.debtId == debt.id).fold<double>(0, (s, p) => s + p.amount);
  final left = _cents(debt.amount - paid);
  return left > 0 ? left : 0;
}

/// Open = not closed and something is still owed.
bool debtIsOpen(Debt debt, List<DebtPayment> payments) => !debt.closed && debtRemaining(debt, payments) > 0;

/// The next due date after paying the one on [dueOn] (null: a one-off bill doesn't repeat).
String? nextDue(String dueOn, String recurrence) {
  final d = fromDateKey(dueOn);
  switch (recurrence) {
    case 'weekly':
      return toDateKey(d.add(const Duration(days: 7)));
    case 'monthly':
      // Same day next month, pulled back to the month's last day (Jan 31 -> Feb 28).
      final last = DateTime(d.year, d.month + 2, 0).day;
      return toDateKey(DateTime(d.year, d.month + 1, d.day > last ? last : d.day));
    case 'yearly':
      final last = DateTime(d.year + 1, d.month + 1, 0).day;
      return toDateKey(DateTime(d.year + 1, d.month, d.day > last ? last : d.day));
    default:
      return null;
  }
}

bool _same(String a, String b) => a.trim().toLowerCase() == b.trim().toLowerCase();

/// The category a bought to-buy item is logged under: one named like its list (the
/// "Groceries" list, Groceries), else Shopping, else Other.
Category? boughtCategory(String listName, List<Category> categories) {
  final expense = categories.where((c) => c.kind == Kind.expense);
  return expense.where((c) => _same(c.name, listName) || _same(tr(c.name), listName)).firstOrNull ??
      expense.where((c) => _same(c.name, 'Shopping')).firstOrNull ??
      expense.where((c) => _same(c.name, 'Other')).firstOrNull ??
      expense.firstOrNull;
}

/// An expense with no amount yet: something marked as bought before its price was known.
bool needsPrice(Txn t) => t.kind == Kind.expense && t.amount == 0;

/// The expense category a bill's payment is logged under: its own, one named like
/// it, Utilities, or Other.
Category? billCategory(Bill bill, List<Category> categories) {
  final expense = categories.where((c) => c.kind == Kind.expense).toList();
  return expense.where((c) => c.id == bill.categoryId).firstOrNull ??
      expense.where((c) => _same(c.name, bill.name)).firstOrNull ??
      expense.where((c) => _same(c.name, 'Utilities')).firstOrNull ??
      expense.where((c) => _same(c.name, 'Other')).firstOrNull ??
      expense.firstOrNull;
}

/// The category a recurring entry is logged under: its own, one named like it, or Other.
Category? ruleCategory(RecurringRule rule, List<Category> categories) {
  final mine = categories.where((c) => c.kind == rule.kind).toList();
  return mine.where((c) => c.id == rule.categoryId).firstOrNull ??
      mine.where((c) => _same(c.name, rule.name)).firstOrNull ??
      mine.where((c) => _same(c.name, 'Other')).firstOrNull ??
      mine.firstOrNull;
}

/// How much of a monthly budget this month's expenses have used.
({double spent, double ratio}) budgetUse(Budget budget, List<Txn> transactions, [DateTime? now]) {
  final month = toDateKey(now ?? DateTime.now()).substring(0, 7);
  final spent = transactions
      .where((t) => t.kind == Kind.expense && t.occurredOn.startsWith(month))
      .where((t) => budget.categoryId == null || t.categoryId == budget.categoryId || _same(t.categoryName, budget.categoryName))
      .fold<double>(0, (s, t) => s + t.amount);
  return (spent: _cents(spent), ratio: budget.amount > 0 ? spent / budget.amount : 0);
}

/// How a dhar movement came about.
enum DharMoveKind { borrowed, lent, repaid, paidBack }

/// One movement of money from dhar: the loan itself or a payment on it. Money in
/// counts with the day's income, money out with its expenses.
class DharMove {
  const DharMove({required this.id, required this.debtId, required this.date, required this.person, required this.walletId, required this.amount, required this.kind});

  final String id;
  final String debtId;
  final String date;
  final String person;
  final String? walletId;

  /// + came into a wallet (borrowed, or a lent amount paid back), − went out.
  final double amount;
  final DharMoveKind kind;

  String get label => switch (kind) {
        DharMoveKind.borrowed => tr('Borrowed from {person}', {'person': person}),
        DharMoveKind.lent => tr('Lent to {person}', {'person': person}),
        DharMoveKind.repaid => tr('Paid back {person}', {'person': person}),
        DharMoveKind.paidBack => tr('{person} paid back', {'person': person}),
      };

  /// The payment's id when this is a payment on a loan; null for the loan itself.
  String? get paymentId => id.startsWith('pay:') ? id.substring(4) : null;
}

/// Money a set of dhar lines put in and took out.
({double inflow, double outflow}) dharTotals(Iterable<DharMove> moves) {
  double i = 0, o = 0;
  for (final m in moves) {
    if (m.amount > 0) {
      i += m.amount;
    } else {
      o -= m.amount;
    }
  }
  return (inflow: i, outflow: o);
}

/// Dhar as ledger lines: borrowing adds to the wallet, paying it back takes it
/// off; lending takes it off, getting it back adds it. The ledger and calendar
/// count money in with the day's income and money out with its expenses.
List<DharMove> dharMoves(List<Debt> debts, List<DebtPayment> payments) {
  final byId = {for (final d in debts) d.id: d};
  return [
    for (final d in debts)
      DharMove(
        id: 'debt:${d.id}',
        debtId: d.id,
        date: d.occurredOn,
        person: d.person,
        walletId: d.walletId,
        amount: d.direction == DebtDirection.lent ? -d.amount : d.amount,
        kind: d.direction == DebtDirection.lent ? DharMoveKind.lent : DharMoveKind.borrowed,
      ),
    for (final p in payments)
      if (byId[p.debtId] case final d?)
        DharMove(
          id: 'pay:${p.id}',
          debtId: d.id,
          date: p.paidOn,
          person: d.person,
          walletId: p.walletId ?? d.walletId,
          amount: d.direction == DebtDirection.lent ? p.amount : -p.amount,
          kind: d.direction == DebtDirection.lent ? DharMoveKind.paidBack : DharMoveKind.repaid,
        ),
  ];
}
