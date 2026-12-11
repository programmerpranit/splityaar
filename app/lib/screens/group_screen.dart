import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/balances.dart';
import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'activity_screen.dart';
import 'confirm_screen.dart';
import 'expense_detail_screen.dart';
import 'expense_editor_screen.dart';
import 'group_settings_screen.dart';
import 'settle_up_screen.dart';

class GroupScreen extends ConsumerStatefulWidget {
  const GroupScreen({super.key, required this.groupId});
  final String groupId;

  @override
  ConsumerState<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends ConsumerState<GroupScreen> {
  bool _recurringChecked = false;

  void _checkRecurring(GroupView v) {
    if (_recurringChecked || v.me == null) return;
    _recurringChecked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(repoProvider)
          .addDueRecurring(v.group.id, v.expenses, v.uid, v.me!.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final view =
        ref.watch(groupViewProvider((groupId: widget.groupId, uid: uid)));
    return view.when(
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink))),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text(s.t('error')))),
      data: (v) {
        if (v == null) {
          return Scaffold(appBar: AppBar(), body: Center(child: Text(s.t('error'))));
        }
        _checkRecurring(v);
        return _GroupBody(v: v);
      },
    );
  }
}

class _GroupBody extends ConsumerWidget {
  const _GroupBody({required this.v});
  final GroupView v;

  void _shareInvite(BuildContext context) {
    final s = S.of(context);
    SharePlus.instance.share(ShareParams(
        text: s.f('inviteShare', {
      'group': v.group.name,
      'link': inviteLink(v.group.inviteCode),
    })));
  }

  void _shareBalances(BuildContext context) {
    final s = S.of(context);
    final lines = v.transfers.isEmpty
        ? s.t('nothingOwed')
        : v.transfers
            .map((t) =>
                '• ${v.nameOf(t.from)} → ${v.nameOf(t.to)}: ${formatPaise(t.amount)}')
            .join('\n');
    SharePlus.instance.share(ShareParams(
        text: s.f('balanceShare', {
      'group': v.group.name,
      'lines': lines,
      'link': inviteLink(v.group.inviteCode),
    })));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final note = NoteColor.of(v.group.colorKey);
    final active = v.members.where((m) => !m.left).toList();
    final myNet = v.myNet;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.group.name, overflow: TextOverflow.ellipsis),
            Text(active.map((m) => m.name).join(', '),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    color: Brand.muted,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0)),
          ],
        ),
        actions: [
          IconButton(
              tooltip: s.t('shareInvite'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _shareInvite(context)),
          IconButton(
              tooltip: s.t('activity'),
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ActivityScreen(groupId: v.group.id)))),
          IconButton(
              tooltip: s.t('settings'),
              icon: const Icon(Icons.tune),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          GroupSettingsScreen(groupId: v.group.id)))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: [
          InkCard(
            color: note.tint,
            shadow: true,
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Positioned.fill(child: Guilloche(color: note.accent)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (myNet > 0
                                        ? s.t('youGetBack')
                                        : myNet < 0
                                            ? s.t('youOwe')
                                            : s.t('settled'))
                                    .toUpperCase(),
                                style: monoLabel(color: Brand.ink),
                              ),
                            ),
                            Text(
                                'NO. ${v.group.inviteCode.substring(0, 4).toUpperCase()}',
                                style: monoLabel(color: Brand.ink)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(formatPaise(myNet.abs()),
                            style: bigNumber(
                                color: myNet < 0 ? Brand.red : Brand.ink)),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.ios_share, size: 18),
                            label: Text(s.t('shareBalance')),
                            onPressed: () => _shareBalances(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(
            s.t('whoPaysWhom'),
            trailing: Text(
              (v.group.simplifyDebts ? s.t('simplified') : s.t('notSimplified'))
                  .toUpperCase(),
              style: monoLabel(),
            ),
          ),
          if (v.transfers.isEmpty)
            InkCard(
              padding: const EdgeInsets.all(16),
              child: Text(s.t('nothingOwed'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            )
          else
            InkCard(
              child: Column(
                children: [
                  for (var i = 0; i < v.transfers.length; i++) ...[
                    if (i > 0) const DashLine(),
                    _TransferRow(v: v, t: v.transfers[i]),
                  ],
                ],
              ),
            ),
          SectionTitle(s.t('expenses')),
          if (v.live.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(s.t('noExpenses'),
                  style: const TextStyle(color: Brand.muted)),
            )
          else
            for (var i = 0; i < v.live.length; i++) ...[
              if (i > 0) const DashLine(),
              _ExpenseRow(v: v, e: v.live[i]),
            ],
        ],
      ),
      floatingActionButton: v.me == null
          ? null
          : SizedBox(
              width: 200,
              child: PressButton(
                label: s.t('addExpense'),
                icon: Icons.add,
                height: 58,
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            ExpenseEditorScreen(groupId: v.group.id))),
              ),
            ),
    );
  }
}

class _TransferRow extends ConsumerWidget {
  const _TransferRow({required this.v, required this.t});
  final GroupView v;
  final Transfer t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final me = v.me;
    final iPay = me != null && t.from == me.id;
    final iGet = me != null && t.to == me.id;
    final pending = v.pendingBetween(t.from, t.to);
    final other = iPay ? t.to : t.from;
    final you = s.t('you');

    final String title;
    if (iPay) {
      title = s.f('youPay', {'name': v.nameOf(t.to)});
    } else {
      title = s.f('xPaysY', {
        'a': v.nameOf(t.from, you: you),
        'b': v.nameOf(t.to, you: s.t('youLower')),
      });
    }

    Widget? action;
    if (iPay) {
      action = pending != null
          ? Text(s.f('waiting', {'name': v.nameOf(t.to)}),
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, color: Brand.muted))
          : _pill(s.t('settleUp'), true, () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SettleUpScreen(
                          groupId: v.group.id,
                          toMember: t.to,
                          amountPaise: t.amount)));
            });
    } else if (iGet) {
      action = pending != null
          ? _pill(s.t('checkPayment'), true, () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ConfirmScreen(
                          groupId: v.group.id, settlementId: pending.id)));
            })
          : _pill(s.t('remind'), false, () {
              SharePlus.instance.share(ShareParams(
                  text: s.f('remindShare', {
                'name': v.nameOf(t.from),
                'group': v.group.name,
                'amt': formatPaise(t.amount),
                'to': me.name,
                'link': inviteLink(v.group.inviteCode),
              })));
            });
    } else if (pending != null) {
      action = Text(s.f('waiting', {'name': v.nameOf(t.to)}),
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 12, color: Brand.muted));
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Avatar(v.member(other)?.initial ?? '?',
              color: memberColors[v.colorIndexOf(other) % memberColors.length]),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(formatPaise(t.amount),
                      style: bigNumber(
                          size: 14, color: iPay ? Brand.red : Brand.green)),
                ],
              ),
            ),
          ),
          if (action != null)
            ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150), child: action),
        ],
      ),
    );
  }

  Widget _pill(String label, bool primary, VoidCallback onTap) => TextButton(
        style: TextButton.styleFrom(
          backgroundColor: primary ? Brand.yellow : Brand.card,
          side: const BorderSide(color: Brand.ink, width: 2),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          minimumSize: const Size(44, 40),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        onPressed: onTap,
        child: Text(label, textAlign: TextAlign.center),
      );
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.v, required this.e});
  final GroupView v;
  final Expense e;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final date = DateTime.fromMillisecondsSinceEpoch(e.date);
    final locale = Localizations.localeOf(context).languageCode;
    final payers = e.paidBy.keys.toList();
    final who = payers.length == 1
        ? v.nameOf(payers.first, you: s.t('you'))
        : s.t('severalPeople');
    return InkWell(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  ExpenseDetailScreen(groupId: v.group.id, expenseId: e.id))),
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            SizedBox(
              width: 42,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat.MMM(locale).format(date).toUpperCase(),
                      style: monoLabel(size: 9)),
                  Text(DateFormat('dd').format(date), style: bigNumber(size: 19)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(e.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                      if (e.repeatMonthly || e.recurringOf != null) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.autorenew, size: 14),
                      ],
                    ],
                  ),
                  Text(
                    e.updatedBy != null
                        ? '${s.f('paidSplit', {'who': who, 'n': e.owedBy.length})} · ✎'
                        : s.f('paidSplit', {'who': who, 'n': e.owedBy.length}),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Brand.muted),
                  ),
                ],
              ),
            ),
            Text(formatPaise(e.amountPaise), style: bigNumber(size: 16)),
          ],
        ),
      ),
    );
  }
}
