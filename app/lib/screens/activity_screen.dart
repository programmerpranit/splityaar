import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'confirm_screen.dart';
import 'expense_detail_screen.dart';

/// Everything that happened in a group, newest first. Deleted expenses
/// can be brought back from here.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key, required this.groupId});
  final String groupId;

  IconData _icon(String kind) => switch (kind) {
        'expense_added' => Icons.add_circle_outline,
        'expense_edited' => Icons.edit_outlined,
        'expense_deleted' => Icons.delete_outline,
        'expense_restored' => Icons.restore,
        'payment_claimed' => Icons.payments_outlined,
        'payment_confirmed' => Icons.verified_outlined,
        'payment_disputed' => Icons.report_outlined,
        'payment_cancelled' => Icons.undo,
        'member_joined' || 'member_added' => Icons.person_add_alt,
        'member_left' => Icons.logout,
        'reminder' => Icons.notifications_active_outlined,
        _ => Icons.tune,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final v = ref.watch(groupViewProvider((groupId: groupId, uid: uid))).value;
    final acts = ref.watch(activityProvider(groupId));
    final locale = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.MMMd(locale).add_jm();

    return Scaffold(
      appBar: AppBar(title: Text(s.t('activity'))),
      body: acts.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Brand.ink)),
        error: (_, _) => Center(child: Text(s.t('error'))),
        data: (list) {
          if (list.isEmpty) {
            return Center(
                child: Text(s.t('noActivity'),
                    style: const TextStyle(color: Brand.muted)));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            itemCount: list.length,
            separatorBuilder: (_, _) => const DashLine(),
            itemBuilder: (context, i) {
              final a = list[i];
              Expense? exp;
              Settlement? st;
              for (final e in v?.expenses ?? const <Expense>[]) {
                if (e.id == a.ref) exp = e;
              }
              for (final x in v?.settlements ?? const <Settlement>[]) {
                if (x.id == a.ref) st = x;
              }
              final who = a.byUid == uid
                  ? s.t('you')
                  : (v?.blocked.contains(a.byUid) ?? false)
                      ? s.t('blockedMember')
                      : a.byName;
              Widget? trailing;
              if (a.kind == 'expense_deleted' &&
                  exp != null &&
                  exp.deleted &&
                  v?.me != null) {
                final e = exp;
                trailing = TextButton(
                  onPressed: () => ref
                      .read(repoProvider)
                      .setExpenseDeleted(groupId, e, false, uid, v!.me!.name),
                  child: Text(s.t('undo')),
                );
              }
              VoidCallback? onTap;
              if (exp != null) {
                final id = exp.id;
                onTap = () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ExpenseDetailScreen(
                            groupId: groupId, expenseId: id)));
              } else if (st != null) {
                final id = st.id;
                onTap = () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            ConfirmScreen(groupId: groupId, settlementId: id)));
              }
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon(a.kind), color: Brand.ink),
                title: Text('$who ${a.text}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                    fmt.format(DateTime.fromMillisecondsSinceEpoch(a.at))),
                trailing: trailing,
                onTap: onTap,
              );
            },
          );
        },
      ),
    );
  }
}
