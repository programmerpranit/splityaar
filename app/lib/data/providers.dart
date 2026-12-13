import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/balances.dart';
import '../l10n/strings.dart';
import 'auth.dart';
import 'models.dart';
import 'repository.dart';

/// Where invite links point. The Vercel page in /web serves this path.
const inviteBaseUrl = 'https://splityaar.pranitpatil.com/j/';
const sourceCodeUrl = 'https://github.com/programmerpranit/splityaar';
const privacyUrl = 'https://splityaar.pranitpatil.com/privacy';

String inviteLink(String code) => '$inviteBaseUrl$code';

/// Pulls the code out of a pasted invite link, or returns the text as is.
String inviteCodeFrom(String input) {
  final trimmed = input.trim();
  final m = RegExp(r'/j/([a-z0-9]+)', caseSensitive: false).firstMatch(trimmed);
  return (m?.group(1) ?? trimmed).toLowerCase();
}

bool looksLikeUpiId(String s) =>
    RegExp(r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-]{1,63}$')
        .hasMatch(s.trim());

final prefsProvider = Provider<SharedPreferences>(
    (ref) => throw UnimplementedError('overridden in main'));

/// The backend's data store. main.dart sets it from lib/backend/.
final repoProvider = Provider<Repository>(
    (ref) => throw UnimplementedError('overridden in main'));

final authStateProvider =
    StreamProvider<AppUser?>((ref) => AuthService.instance.userChanges());

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final code = ref.read(prefsProvider).getString('locale');
    return Locale(code ?? 'en');
  }

  void set(String code) {
    ref.read(prefsProvider).setString('locale', code);
    state = Locale(code);
  }
}

final localeProvider =
    NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

/// The UPI ID this person uses by default when they create or join a group.
class DefaultUpiNotifier extends Notifier<String> {
  @override
  String build() => ref.read(prefsProvider).getString('upiId') ?? '';

  void set(String v) {
    ref.read(prefsProvider).setString('upiId', v.trim());
    state = v.trim();
  }
}

final defaultUpiProvider =
    NotifierProvider<DefaultUpiNotifier, String>(DefaultUpiNotifier.new);

/// People this person has blocked, by uid, kept on this phone. Their names,
/// expense titles and notes are hidden in every group (balances still count
/// their expenses, so the numbers stay right). Unblock from group settings.
class BlockedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() =>
      (ref.read(prefsProvider).getStringList('blockedUids') ?? const []).toSet();

  void setBlocked(String uid, bool blocked) {
    final next = {...state};
    blocked ? next.add(uid) : next.remove(uid);
    ref.read(prefsProvider).setStringList('blockedUids', next.toList());
    state = next;
  }
}

final blockedProvider =
    NotifierProvider<BlockedNotifier, Set<String>>(BlockedNotifier.new);

final myGroupsProvider = StreamProvider.family<List<Group>, String>(
    (ref, uid) => ref.watch(repoProvider).watchMyGroups(uid));

final groupProvider = StreamProvider.family<Group?, String>(
    (ref, id) => ref.watch(repoProvider).watchGroup(id));

final membersProvider = StreamProvider.family<List<Member>, String>(
    (ref, id) => ref.watch(repoProvider).watchMembers(id));

final expensesProvider = StreamProvider.family<List<Expense>, String>(
    (ref, id) => ref.watch(repoProvider).watchExpenses(id));

final settlementsProvider = StreamProvider.family<List<Settlement>, String>(
    (ref, id) => ref.watch(repoProvider).watchSettlements(id));

final activityProvider = StreamProvider.family<List<Activity>, String>(
    (ref, id) => ref.watch(repoProvider).watchActivity(id));

/// Everything a group screen needs, worked out once.
class GroupView {
  GroupView({
    required this.group,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.uid,
    this.blocked = const {},
  })  : live = expenses.where((e) => !e.deleted).toList(),
        net = netBalances(
          memberIds: members.map((m) => m.id),
          expenses: expenses,
          settlements: settlements,
        ),
        transfers = groupTransfers(group, members, expenses, settlements);

  final Group group;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Expense> live;
  final List<Settlement> settlements;
  final String uid;

  /// Uids this person has blocked; see [blockedProvider].
  final Set<String> blocked;
  final Map<String, int> net;
  final List<Transfer> transfers;

  Member? get me {
    for (final m in members) {
      if (m.uid == uid) return m;
    }
    return null;
  }

  int get myNet => me == null ? 0 : (net[me!.id] ?? 0);

  Member? member(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  String nameOf(String memberId, {String? you}) {
    final m = member(memberId);
    if (m == null) return '?';
    if (you != null && m.uid == uid) return you;
    return m.name;
  }

  int colorIndexOf(String memberId) {
    final i = members.indexWhere((m) => m.id == memberId);
    return i < 0 ? 0 : i;
  }

  /// A payment someone said they made that is still waiting for this pair.
  Settlement? pendingBetween(String from, String to) {
    for (final s in settlements) {
      if (s.status == SettlementStatus.claimed &&
          s.fromMember == from &&
          s.toMember == to) {
        return s;
      }
    }
    return null;
  }

  /// Claims waiting for the signed-in person to confirm.
  List<Settlement> get waitingOnMe => me == null
      ? const []
      : settlements
          .where((s) =>
              s.status == SettlementStatus.claimed && s.toMember == me!.id)
          .toList();
}

typedef GroupKey = ({String groupId, String uid});

final groupViewProvider =
    Provider.family<AsyncValue<GroupView?>, GroupKey>((ref, key) {
  final g = ref.watch(groupProvider(key.groupId));
  final m = ref.watch(membersProvider(key.groupId));
  final e = ref.watch(expensesProvider(key.groupId));
  final s = ref.watch(settlementsProvider(key.groupId));
  for (final a in [g, m, e, s]) {
    if (a.hasError) return AsyncValue.error(a.error!, a.stackTrace!);
  }
  if (!g.hasValue || !m.hasValue || !e.hasValue || !s.hasValue) {
    return const AsyncValue.loading();
  }
  final group = g.value;
  if (group == null) return const AsyncValue.data(null);
  final blocked = ref.watch(blockedProvider);
  final strings = S(ref.watch(localeProvider));
  return AsyncValue.data(GroupView(
    group: group,
    members: [
      for (final x in m.value!)
        x.uid != null && blocked.contains(x.uid)
            ? Member(
                id: x.id,
                name: strings.t('blockedMember'),
                uid: x.uid,
                joinedAt: x.joinedAt,
                left: x.left)
            : x,
    ],
    expenses: [
      for (final x in e.value!)
        blocked.contains(x.createdBy)
            ? x.copyWith(title: strings.t('hiddenBlocked'), note: '')
            : x,
    ],
    settlements: s.value!,
    uid: key.uid,
    blocked: blocked,
  ));
});
