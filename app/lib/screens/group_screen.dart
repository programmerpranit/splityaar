import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/balances.dart';
import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../data/push.dart';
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
      // First time in a group is when notifications make sense, so the
      // system prompt is asked here, not at sign-in.
      PushService.instance.register(v.uid,
          ref.read(localeProvider).languageCode, ask: true);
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
          _NudgeBanner(v: v),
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
          : _pill(s.t('remind'), false,
              () => showRemindSheet(context, ref, v, t));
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

const _day = 24 * 60 * 60 * 1000;

/// The newest reminder [byUid] sent to member [toMember], if any.
Activity? lastReminder(List<Activity> acts,
    {required String toMember, String? byUid}) {
  Activity? best;
  for (final a in acts) {
    if (a.kind != 'reminder' || a.ref != toMember) continue;
    if (byUid != null && a.byUid != byUid) continue;
    if (best == null || a.at > best.at) best = a;
  }
  return best;
}

/// Remind someone who owes you: a nudge they see in the app, or a message
/// on WhatsApp or any app with your UPI ID in it. Push notifications need
/// Cloud Functions on Firebase's paid plan, so they come later.
void showRemindSheet(
    BuildContext context, WidgetRef ref, GroupView v, Transfer t) {
  final s = S.of(context);
  final me = v.me;
  final debtor = v.member(t.from);
  if (me == null || debtor == null) return;
  final acts = ref.read(activityProvider(v.group.id)).value ?? const [];
  final last = lastReminder(acts, toMember: debtor.id, byUid: v.uid);
  final nudgedToday =
      last != null && DateTime.now().millisecondsSinceEpoch - last.at < _day;
  final joined = debtor.uid != null && !debtor.left;
  final amt = formatPaise(t.amount);
  final String upi = me.upiId?.trim() ?? ref.read(defaultUpiProvider).trim();

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Brand.paper,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.f('remindSheetTitle', {'name': debtor.name, 'amt': amt}),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (joined)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(s.t('remindInApp'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(nudgedToday
                    ? s.f('remindedToday', {'name': debtor.name})
                    : s.f('remindInAppSub', {'name': debtor.name})),
                enabled: !nudgedToday,
                onTap: () {
                  ref
                      .read(repoProvider)
                      .remind(v.group.id, debtor, t.amount, v.uid, me.name);
                  PushService.instance.remind(v.group.id, debtor.id);
                  Navigator.pop(c);
                  showInfo(context, s.f('nudgeSent', {'name': debtor.name}));
                },
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(s.f('remindNotJoined', {'name': debtor.name}),
                    style: const TextStyle(color: Brand.muted)),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chat_outlined),
              title: Text(s.t('remindByMessage'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.t('remindByMessageSub')),
              onTap: () {
                Navigator.pop(c);
                final args = {
                  'name': debtor.name,
                  'group': v.group.name,
                  'amt': amt,
                  'to': me.name,
                  'upi': upi,
                  'link': inviteLink(v.group.inviteCode),
                };
                SharePlus.instance.share(ShareParams(
                    text: s.f(
                        upi.isEmpty ? 'remindShare' : 'remindShareUpi', args)));
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Shows "Rahul asked you to settle ₹500" when someone nudged you in the
/// last week, until you mark a payment, settle up, or close it.
class _NudgeBanner extends ConsumerStatefulWidget {
  const _NudgeBanner({required this.v});
  final GroupView v;

  @override
  ConsumerState<_NudgeBanner> createState() => _NudgeBannerState();
}

class _NudgeBannerState extends ConsumerState<_NudgeBanner> {
  @override
  Widget build(BuildContext context) {
    final v = widget.v;
    final s = S.of(context);
    final me = v.me;
    if (me == null || v.myNet >= 0) return const SizedBox.shrink();
    final acts = ref.watch(activityProvider(v.group.id)).value ?? const [];
    final nudge = lastReminder(acts, toMember: me.id);
    if (nudge == null ||
        DateTime.now().millisecondsSinceEpoch - nudge.at > 7 * _day) {
      return const SizedBox.shrink();
    }
    final paidSince = acts.any((a) =>
        a.kind == 'payment_claimed' && a.byUid == v.uid && a.at > nudge.at);
    final prefs = ref.read(prefsProvider);
    final key = 'nudgeSeen_${v.group.id}';
    if (paidSince || prefs.getString(key) == nudge.id) {
      return const SizedBox.shrink();
    }

    Member? sender;
    for (final m in v.members) {
      if (m.uid == nudge.byUid) sender = m;
    }
    Transfer? toSender;
    for (final t in v.transfers) {
      if (t.from == me.id && t.to == sender?.id) toSender = t;
    }
    final amt = formatPaise(toSender?.amount ?? nudge.amountPaise ?? 0);

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: InkCard(
        color: Brand.yellow.withValues(alpha: 0.35),
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(
          children: [
            const Icon(Icons.notifications_active_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  s.f('nudgeBanner', {'name': nudge.byName, 'amt': amt}),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (toSender != null && v.pendingBetween(me.id, toSender.to) == null)
              TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SettleUpScreen(
                            groupId: v.group.id,
                            toMember: toSender!.to,
                            amountPaise: toSender.amount))),
                child: Text(s.t('settleUp')),
              ),
            IconButton(
              tooltip: s.t('cancel'),
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                prefs.setString(key, nudge.id);
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }
}
