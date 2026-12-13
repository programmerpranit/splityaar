import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import '../widgets/safety.dart';
import 'expense_editor_screen.dart';

class ExpenseDetailScreen extends ConsumerWidget {
  const ExpenseDetailScreen(
      {super.key, required this.groupId, required this.expenseId});
  final String groupId;
  final String expenseId;

  String _whoByUid(GroupView v, String? uid, S s) {
    if (uid == null) return '?';
    if (uid == v.uid) return s.t('you');
    for (final m in v.members) {
      if (m.uid == uid) return m.name;
    }
    return '?';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final v = ref.watch(groupViewProvider((groupId: groupId, uid: uid))).value;
    Expense? e;
    for (final x in v?.expenses ?? const <Expense>[]) {
      if (x.id == expenseId) e = x;
    }
    if (v == null || e == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink)));
    }
    final exp = e;
    final locale = Localizations.localeOf(context).languageCode;
    final date = DateTime.fromMillisecondsSinceEpoch(exp.date);
    final repo = ref.read(repoProvider);
    final myName = v.me?.name ?? '';

    void delete() {
      repo.setExpenseDeleted(groupId, exp, true, uid, myName);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
        content: Text(s.t('deleted')),
        action: SnackBarAction(
          label: s.t('undo'),
          onPressed: () =>
              repo.setExpenseDeleted(groupId, exp, false, uid, myName),
        ),
      ));
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!exp.deleted && v.me != null) ...[
            IconButton(
              tooltip: s.t('edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          ExpenseEditorScreen(groupId: groupId, existing: exp))),
            ),
            IconButton(
                tooltip: s.t('delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: delete),
          ],
          IconButton(
            tooltip: s.t('report'),
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => showReportSheet(context, ref,
                groupId: groupId, expenseId: exp.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text(DateFormat.yMMMMd(locale).format(date).toUpperCase(),
              style: monoLabel()),
          const SizedBox(height: 4),
          Text(exp.title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(formatPaise(exp.amountPaise),
              style: bigNumber(color: exp.deleted ? Brand.muted : Brand.ink)),
          if (exp.isForeign)
            Text(
              '${formatPaise(exp.originalAmount ?? 0, symbol: '${exp.currency} ')}'
              ' × ${exp.rate}',
              style: const TextStyle(color: Brand.muted),
            ),
          if (exp.deleted)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Text(s.t('deleted'),
                      style: const TextStyle(
                          color: Brand.red, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => repo.setExpenseDeleted(
                        groupId, exp, false, uid, myName),
                    child: Text(s.t('undo')),
                  ),
                ],
              ),
            ),
          SectionTitle(s.t('paidBy')),
          InkCard(
            child: Column(children: [
              for (final p in exp.paidBy.entries)
                _row(v, p.key, p.value, s, Brand.green),
            ]),
          ),
          SectionTitle(s.t('shareOfEach')),
          InkCard(
            child: Column(children: [
              for (final o in exp.owedBy.entries)
                _row(v, o.key, o.value, s, Brand.ink),
            ]),
          ),
          if (exp.note.isNotEmpty) ...[
            SectionTitle(s.t('note').replaceAll(RegExp(r'\s*\(.*\)'), '')),
            Text(exp.note),
          ],
          const SizedBox(height: 20),
          Text(s.f('addedBy', {'who': _whoByUid(v, exp.createdBy, s)}),
              style: const TextStyle(color: Brand.muted, fontSize: 13)),
          if (exp.updatedBy != null)
            Text(s.f('editedBy', {'who': _whoByUid(v, exp.updatedBy, s)}),
                style: const TextStyle(color: Brand.muted, fontSize: 13)),
          if (exp.repeatMonthly || exp.recurringOf != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                const Icon(Icons.autorenew, size: 16, color: Brand.muted),
                const SizedBox(width: 6),
                Text(s.t('repeatMonthly'),
                    style: const TextStyle(color: Brand.muted, fontSize: 13)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _row(GroupView v, String memberId, int paise, S s, Color color) =>
      SizedBox(
        height: 52,
        child: Row(
          children: [
            Avatar(v.member(memberId)?.initial ?? '?',
                color: memberColors[v.colorIndexOf(memberId) % memberColors.length],
                size: 32),
            const SizedBox(width: 12),
            Expanded(
                child: Text(v.nameOf(memberId, you: s.t('you')),
                    style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(formatPaise(paise),
                style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      );
}
