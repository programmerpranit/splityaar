import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import '../widgets/safety.dart';

/// Builds a CSV of a group's expenses, one row per expense.
String expensesCsv(GroupView v) {
  String q(Object? x) => '"${'${x ?? ''}'.replaceAll('"', '""')}"';
  String people(Map<String, int> m) =>
      m.entries.map((e) => '${v.nameOf(e.key)}: ${plainAmount(e.value)}').join('; ');
  final rows = <String>[
    [
      'Date', 'Title', 'Amount (INR)', 'Currency', 'Original amount', 'Rate',
      'Paid by', 'Split', 'Note', 'Deleted',
    ].map(q).join(','),
  ];
  final fmt = DateFormat('yyyy-MM-dd');
  for (final e in v.expenses) {
    rows.add([
      fmt.format(DateTime.fromMillisecondsSinceEpoch(e.date)),
      e.title,
      plainAmount(e.amountPaise),
      e.currency,
      e.isForeign ? plainAmount(e.originalAmount ?? 0) : '',
      e.rate ?? '',
      people(e.paidBy),
      people(e.owedBy),
      e.note,
      e.deleted ? 'yes' : '',
    ].map(q).join(','));
  }
  return rows.join('\r\n');
}

class GroupSettingsScreen extends ConsumerStatefulWidget {
  const GroupSettingsScreen({super.key, required this.groupId});
  final String groupId;

  @override
  ConsumerState<GroupSettingsScreen> createState() =>
      _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends ConsumerState<GroupSettingsScreen> {
  final _name = TextEditingController();
  final _upi = TextEditingController();
  final _newMember = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _name.dispose();
    _upi.dispose();
    _newMember.dispose();
    super.dispose();
  }

  Future<void> _leave(GroupView v) async {
    final s = S.of(context);
    final me = v.me;
    if (me == null) return;
    if (v.myNet != 0) {
      showInfo(context, s.t('leaveBlocked'));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(s.f('leaveConfirm', {'group': v.group.name})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true), child: Text(s.t('leave'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    try {
      await ref.read(repoProvider).leaveGroup(v.group, me, v.uid);
      nav.popUntil((r) => r.isFirst);
    } catch (_) {
      if (mounted) showInfo(context, s.t('error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final v = ref.watch(groupViewProvider((groupId: widget.groupId, uid: uid))).value;
    if (v == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink)));
    }
    if (!_filled) {
      _filled = true;
      _name.text = v.group.name;
      _upi.text = v.me?.upiId ?? '';
    }
    final repo = ref.read(repoProvider);
    final myName = v.me?.name ?? '';
    final g = v.group;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: s.t('groupName'),
              suffixIcon: IconButton(
                icon: const Icon(Icons.check),
                onPressed: () {
                  final n = _name.text.trim();
                  if (n.isEmpty || n == g.name) return;
                  repo.updateGroup(g, uid, myName, name: n);
                  FocusScope.of(context).unfocus();
                  showInfo(context, s.t('done'));
                },
              ),
            ),
          ),
          SectionTitle(s.t('color')),
          Wrap(
            spacing: 10,
            children: [
              for (final c in NoteColor.all)
                GestureDetector(
                  onTap: () => repo.updateGroup(g, uid, myName, colorKey: c.key),
                  child: Semantics(
                    label: c.label,
                    selected: c.key == g.colorKey,
                    button: true,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.tint,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Brand.ink, width: c.key == g.colorKey ? 3 : 1.5),
                      ),
                      child: Center(
                        child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                                color: c.accent, shape: BoxShape.circle)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('simplifyToggle'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(s.t('simplifyHelp')),
            value: g.simplifyDebts,
            onChanged: (x) => repo.updateGroup(g, uid, myName, simplifyDebts: x),
          ),

          if (v.me != null) ...[
            SectionTitle(s.t('myUpiInGroup')),
            TextField(
              controller: _upi,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                hintText: 'name@okbank',
                helperText: s.t('upiHelp'),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check),
                  onPressed: () {
                    final u = _upi.text.trim();
                    if (u.isNotEmpty && !looksLikeUpiId(u)) {
                      showInfo(context, s.t('invalidUpi'));
                      return;
                    }
                    repo.updateMyMember(g.id, v.me!, upiId: u);
                    if (u.isNotEmpty) ref.read(defaultUpiProvider.notifier).set(u);
                    FocusScope.of(context).unfocus();
                    showInfo(context, s.t('done'));
                  },
                ),
              ),
            ),
          ],

          SectionTitle(s.t('membersTitle')),
          InkCard(
            child: Column(
              children: [
                for (var i = 0; i < v.members.length; i++) ...[
                  if (i > 0) const DashLine(),
                  _memberRow(v, v.members[i], s),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newMember,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: s.t('addMember'),
              hintText: s.t('addMemberHint'),
              suffixIcon: IconButton(
                icon: const Icon(Icons.person_add_alt),
                onPressed: () {
                  final n = _newMember.text.trim();
                  if (n.isEmpty) return;
                  repo.addGhostMember(g.id, n, uid, myName);
                  _newMember.clear();
                },
              ),
            ),
          ),

          SectionTitle(s.t('shareInvite')),
          SelectableText(inviteLink(g.inviteCode),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(s.t('shareInvite')),
                  onPressed: () => SharePlus.instance.share(ShareParams(
                      text: s.f('inviteShare',
                          {'group': g.name, 'link': inviteLink(g.inviteCode)}))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.autorenew, size: 18),
                  label: Text(s.t('newLink')),
                  onPressed: () {
                    repo.resetInvite(g, uid, myName);
                    showInfo(context, s.t('newLinkHelp'));
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: const Icon(Icons.table_view_outlined, size: 18),
            label: Text(s.t('exportCsv')),
            onPressed: () {
              final csv = expensesCsv(v);
              final safe = g.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
              SharePlus.instance.share(ShareParams(
                subject: g.name,
                files: [
                  XFile.fromData(utf8.encode(csv),
                      mimeType: 'text/csv', name: 'splityaar-$safe.csv'),
                ],
                fileNameOverrides: ['splityaar-$safe.csv'],
              ));
            },
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.flag_outlined),
            label: Text(s.t('reportGroup')),
            onPressed: () => showReportSheet(context, ref, groupId: g.id),
          ),
          if (v.me != null)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Brand.red),
              icon: const Icon(Icons.logout),
              label: Text(s.t('leave')),
              onPressed: () => _leave(v),
            ),
        ],
      ),
    );
  }

  Widget _memberRow(GroupView v, Member m, S s) {
    final status = m.uid != null && v.blocked.contains(m.uid)
        ? s.t('blocked')
        : m.left
            ? s.t('leftGroup')
            : m.uid == null
            ? s.t('notJoined')
            : (m.upiId?.isNotEmpty ?? false)
                ? m.upiId!
                : '';
    final net = v.net[m.id] ?? 0;
    final isMe = m.uid != null && m.uid == v.uid;
    // Tap someone else to report them, or to block someone who has joined.
    return InkWell(
      onTap: isMe
          ? null
          : () => showMemberSafetySheet(context, ref, v.group.id, m),
      child: SizedBox(
      height: 56,
      child: Row(
        children: [
          Avatar(m.initial,
              color: memberColors[v.colorIndexOf(m.id) % memberColors.length],
              size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.uid == v.uid ? '${m.name} (${s.t('you')})' : m.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: m.left ? Brand.muted : Brand.ink)),
                if (status.isNotEmpty)
                  Text(status,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Brand.muted)),
              ],
            ),
          ),
          Text(net == 0 ? '—' : formatPaise(net, showPlus: true),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: net > 0
                      ? Brand.green
                      : net < 0
                          ? Brand.red
                          : Brand.muted)),
        ],
      ),
    ),
    );
  }
}
