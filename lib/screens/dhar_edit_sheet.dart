// Changing or deleting a dhar line from the ledger or a calendar day's
// Transactions tab: the loan itself (DebtForm: who, which way, how much, dates,
// wallet, note) or one payment on it (amount, date, wallet). A paid-off debt
// closes itself and one owing again reopens.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../util/format.dart';
import '../util/i18n.dart';
import '../util/money.dart';
import '../widgets/ui.dart';
import '../widgets/wallet_picker.dart';
import 'dhar_screen.dart' show DebtForm;

/// The pen on a dhar line: the loan's editor, or its payment's.
Future<void> openDharEditor(BuildContext context, DharMove m) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => _DharEditSheet(move: m),
    );

/// The bin on a dhar line: asks, then deletes a payment alone or a loan with its payments.
Future<void> deleteDharMove(BuildContext context, DharMove m) async {
  final app = context.read<AppState>();
  final pay = m.paymentId;
  final lent = m.kind == DharMoveKind.lent || m.kind == DharMoveKind.paidBack;
  final ask = pay != null
      ? tr('Remove this payment?')
      : lent
          ? tr('Delete this loan to {person} and its payments?', {'person': m.person})
          : tr('Delete this loan from {person} and its payments?', {'person': m.person});
  if (!await confirm(context, ask, action: tr('Delete'))) return;
  try {
    if (pay != null) {
      await app.removeDebtPayment(pay);
    } else {
      await app.removeDebt(m.debtId);
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

class _DharEditSheet extends StatelessWidget {
  const _DharEditSheet({required this.move});
  final DharMove move;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final app = context.watch<AppState>();
    final inset = MediaQuery.of(context).viewInsets.bottom;
    final debt = app.debts.where((d) => d.id == move.debtId).firstOrNull;
    final payId = move.paymentId;
    final payment = payId == null ? null : app.debtPayments.where((x) => x.id == payId).firstOrNull;
    final gone = debt == null || (payId != null && payment == null);

    final Widget body = gone
        ? Text(tr('This dhar entry is gone — it may have been deleted.'), style: bodyStyle(p, 14, color: p.muted(0.5)))
        : payment != null
            ? _PaymentForm(debt: debt, payment: payment)
            : DebtForm(debt: debt, onDone: () => Navigator.pop(context));

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: p.inkA(0.2), borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 14),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Label(fmt(fromDateKey(move.date), 'EEE · MMM d, yyyy')),
                    const SizedBox(height: 4),
                    Text(payment != null ? move.label : tr('Edit dhar'), maxLines: 2, overflow: TextOverflow.ellipsis, style: displayStyle(p, 26)),
                  ]),
                ),
                IconButton(tooltip: tr('Close'), onPressed: () => Navigator.pop(context), icon: Icon(LucideIcons.x, color: p.muted(0.4))),
              ]),
            ),
            Divider(color: p.line, height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + MediaQuery.of(context).padding.bottom),
                child: body,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.debt, required this.payment});
  final Debt debt;
  final DebtPayment payment;

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  late final _amount = TextEditingController(text: groupNumber(widget.payment.amount).replaceAll(',', ''));
  late DateTime _date = fromDateKey(widget.payment.paidOn);
  late String? _walletId = widget.payment.walletId;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final app = context.watch<AppState>();
    final debt = widget.debt;
    final lent = debt.direction == DebtDirection.lent;
    // What's owed without this payment: the most it can be.
    final most = debtRemaining(debt, app.debtPayments.where((x) => x.id != widget.payment.id).toList());
    final value = parseAmount(_amount.text);
    final wallet = _walletId ?? debt.walletId ?? defaultWallet(app.wallets)?.id;

    Future<void> save() async {
      if (value == null || _busy) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        final amount = ((value < most ? value : most) * 100).roundToDouble() / 100;
        await app.editDebtPayment(widget.payment.id, amount: amount, paidOn: toDateKey(_date), walletId: wallet);
        if (context.mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = e is PostgrestException ? e.message : e.toString().replaceFirst('Exception: ', '');
          });
        }
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        lent
            ? tr('{person} paid you back. At most {amount} is owed on this loan.', {'person': debt.person, 'amount': formatCurrency(most)})
            : tr('You paid {person} back. At most {amount} is owed on this loan.', {'person': debt.person, 'amount': formatCurrency(most)}),
        style: bodyStyle(p, 13.5, color: p.muted(0.6), height: 1.45),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: FieldBlock(label: tr('Amount'), child: AmountField(controller: _amount, semanticLabel: tr('Payment amount')))),
        const SizedBox(width: 10),
        Expanded(
          child: FieldBlock(
            label: tr('Date'),
            child: DateButton(value: _date, hint: tr('Date'), lastDate: DateTime.now(), onPicked: (d) => setState(() => _date = d ?? _date)),
          ),
        ),
      ]),
      if (app.walletsReady && app.wallets.isNotEmpty) ...[
        const SizedBox(height: 14),
        WalletPicker(value: wallet, onChanged: (id) => setState(() => _walletId = id), label: lent ? tr('Received into') : tr('Paid out of')),
      ],
      if (value != null && value > most) ...[
        const SizedBox(height: 10),
        Text(tr("Only {amount} is owed — that's what will be saved.", {'amount': formatCurrency(most)}), style: bodyStyle(p, 12, color: p.accent)),
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: bodyStyle(p, 12, color: p.expense)),
      ],
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: HairlineButton(height: 44, onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'), style: bodyStyle(p, 14, color: p.muted(0.8))))),
        const SizedBox(width: 10),
        Expanded(child: PrimaryButton(expand: true, label: tr('Save'), height: 44, busy: _busy, onPressed: value != null && !_busy ? save : null)),
      ]),
    ]);
  }
}
