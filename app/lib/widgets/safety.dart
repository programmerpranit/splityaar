import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';

/// Asks why, then sends a report about a group, an expense or a member.
/// Reports land in Firestore `reports/`, which only the developer can read;
/// release-checklist.md says how they are handled within 24 hours.
Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  String? expenseId,
  String? memberId,
}) async {
  final s = S.of(context);
  final uid = ref.read(authStateProvider).value?.uid;
  if (uid == null) return;
  final note = TextEditingController();
  var reason = reportReasons.first;
  final send = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Brand.paper,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('reportTitle'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(s.t('reportHelp'), style: const TextStyle(color: Brand.muted)),
            const SizedBox(height: 12),
            Text(
              s.t('reportWhy'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            RadioGroup<String>(
              groupValue: reason,
              onChanged: (v) => setState(() => reason = v ?? reason),
              child: Column(
                children: [
                  for (final r in reportReasons)
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: r,
                      title: Text(s.t('reason_$r')),
                    ),
                ],
              ),
            ),
            TextField(
              controller: note,
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(labelText: s.t('reportNote')),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.t('reportSend')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (send != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  await ref
      .read(repoProvider)
      .report(
        uid: uid,
        groupId: groupId,
        expenseId: expenseId,
        memberId: memberId,
        reason: reason,
        note: note.text,
      );
  messenger.showSnackBar(SnackBar(content: Text(s.t('reportSent'))));
}

/// Report or block another member: opened by tapping them in group settings.
Future<void> showMemberSafetySheet(
  BuildContext context,
  WidgetRef ref,
  String groupId,
  Member m,
) async {
  final s = S.of(context);
  final memberUid = m.uid;
  final isBlocked =
      memberUid != null && ref.read(blockedProvider).contains(memberUid);
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Brand.paper,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text(s.t('report')),
            onTap: () => Navigator.pop(ctx, 'report'),
          ),
          if (memberUid != null)
            ListTile(
              leading: Icon(
                isBlocked ? Icons.lock_open : Icons.block,
                color: isBlocked ? Brand.ink : Brand.red,
              ),
              title: Text(
                s.t(isBlocked ? 'unblock' : 'block'),
                style: TextStyle(color: isBlocked ? Brand.ink : Brand.red),
              ),
              onTap: () => Navigator.pop(ctx, isBlocked ? 'unblock' : 'block'),
            ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
    case 'report':
      await showReportSheet(context, ref, groupId: groupId, memberId: m.id);
    case 'unblock':
      ref.read(blockedProvider.notifier).setBlocked(memberUid!, false);
    case 'block':
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Brand.paper,
          title: Text(s.f('blockTitle', {'name': m.name})),
          content: Text(s.t('blockHelp')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.t('cancel')),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Brand.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.t('block')),
            ),
          ],
        ),
      );
      if (ok == true) {
        ref.read(blockedProvider.notifier).setBlocked(memberUid!, true);
      }
  }
}
