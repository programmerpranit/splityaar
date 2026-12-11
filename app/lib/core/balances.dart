/// Balance math. Runs on the phone (and the same algorithm runs on the web
/// join page), because the free Firebase plan has no Cloud Functions.
library;

import '../data/models.dart';

/// One "who pays whom" line.
class Transfer {
  const Transfer(this.from, this.to, this.amount);
  final String from; // member id who pays
  final String to; // member id who gets paid
  final int amount; // paise

  @override
  bool operator ==(Object other) =>
      other is Transfer &&
      other.from == from &&
      other.to == to &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(from, to, amount);

  @override
  String toString() => 'Transfer($from -> $to: $amount)';
}

/// Whether an expense moves balances: not deleted, and what was paid and
/// what is owed each add up to its total, with no negative parts.
///
/// The database rules can't add up a map, so a member with a modified app
/// could save an expense that doesn't balance. Skipping it here keeps every
/// balance honest on every phone and on the join page.
bool countsInBalances(Expense e) {
  if (e.deleted || e.amountPaise <= 0) return false;
  bool adds(Map<String, int> parts) =>
      parts.isNotEmpty &&
      parts.values.every((p) => p >= 0) &&
      parts.values.fold<int>(0, (a, b) => a + b) == e.amountPaise;
  return adds(e.paidBy) && adds(e.owedBy);
}

/// Net position of each member in paise. Positive means the group owes
/// them money ("gets back"), negative means they owe.
///
/// Only confirmed settlements move balances: a payment someone says they made
/// counts once the person who got it confirms it.
Map<String, int> netBalances({
  required Iterable<String> memberIds,
  required Iterable<Expense> expenses,
  required Iterable<Settlement> settlements,
}) {
  final net = {for (final id in memberIds) id: 0};
  for (final e in expenses) {
    if (!countsInBalances(e)) continue;
    e.paidBy.forEach((id, paise) => net[id] = (net[id] ?? 0) + paise);
    e.owedBy.forEach((id, paise) => net[id] = (net[id] ?? 0) - paise);
  }
  for (final s in settlements) {
    if (s.status != SettlementStatus.confirmed || s.amountPaise <= 0) continue;
    net[s.fromMember] = (net[s.fromMember] ?? 0) + s.amountPaise;
    net[s.toMember] = (net[s.toMember] ?? 0) - s.amountPaise;
  }
  return net;
}

/// Turns net balances into the fewest practical transfers: the largest
/// debtor pays the largest creditor, repeated until everyone is square.
/// The result has at most n-1 lines for n people with a balance.
List<Transfer> simplifyDebts(Map<String, int> net) {
  final creditors = <MapEntry<String, int>>[];
  final debtors = <MapEntry<String, int>>[];
  for (final e in net.entries) {
    if (e.value > 0) creditors.add(MapEntry(e.key, e.value));
    if (e.value < 0) debtors.add(MapEntry(e.key, -e.value));
  }
  final out = <Transfer>[];
  int byAmountThenId(MapEntry<String, int> a, MapEntry<String, int> b) {
    final c = b.value.compareTo(a.value);
    return c != 0 ? c : a.key.compareTo(b.key);
  }

  while (creditors.isNotEmpty && debtors.isNotEmpty) {
    creditors.sort(byAmountThenId);
    debtors.sort(byAmountThenId);
    final c = creditors.first;
    final d = debtors.first;
    final amount = c.value < d.value ? c.value : d.value;
    out.add(Transfer(d.key, c.key, amount));
    creditors[0] = MapEntry(c.key, c.value - amount);
    debtors[0] = MapEntry(d.key, d.value - amount);
    creditors.removeWhere((e) => e.value == 0);
    debtors.removeWhere((e) => e.value == 0);
  }
  return out;
}

/// Debts without simplifying: who owes whom from each expense, netted only
/// between the same two people. Used when a group turns simplifying off.
List<Transfer> pairwiseDebts({
  required Iterable<Expense> expenses,
  required Iterable<Settlement> settlements,
}) {
  // owes[a][b] = paise a owes b
  final owes = <String, Map<String, int>>{};
  void add(String a, String b, int paise) {
    if (a == b || paise == 0) return;
    owes.putIfAbsent(a, () => {});
    owes[a]![b] = (owes[a]![b] ?? 0) + paise;
  }

  for (final e in expenses) {
    if (!countsInBalances(e)) continue;
    for (final owed in e.owedBy.entries) {
      // Each person's share is owed to the payers in proportion to what
      // each payer put in. Largest remainder keeps it exact.
      final parts = _proportional(owed.value, e.paidBy);
      parts.forEach((payer, paise) => add(owed.key, payer, paise));
    }
  }
  for (final s in settlements) {
    if (s.status != SettlementStatus.confirmed || s.amountPaise <= 0) continue;
    add(s.toMember, s.fromMember, s.amountPaise);
  }

  final out = <Transfer>[];
  final people = {...owes.keys, ...owes.values.expand((m) => m.keys)}.toList()
    ..sort();
  for (var i = 0; i < people.length; i++) {
    for (var j = i + 1; j < people.length; j++) {
      final a = people[i], b = people[j];
      final diff = (owes[a]?[b] ?? 0) - (owes[b]?[a] ?? 0);
      if (diff > 0) out.add(Transfer(a, b, diff));
      if (diff < 0) out.add(Transfer(b, a, -diff));
    }
  }
  out.sort((x, y) => y.amount.compareTo(x.amount));
  return out;
}

Map<String, int> _proportional(int amount, Map<String, int> weights) {
  final sum = weights.values.fold<int>(0, (a, b) => a + b);
  if (sum == 0) return {};
  final out = <String, int>{};
  final rem = <String, int>{};
  var given = 0;
  weights.forEach((k, w) {
    out[k] = amount * w ~/ sum;
    rem[k] = amount * w % sum;
    given += out[k]!;
  });
  final order = rem.keys.toList()..sort((a, b) => rem[b]!.compareTo(rem[a]!));
  var left = amount - given;
  for (final k in order) {
    if (left == 0) break;
    out[k] = out[k]! + 1;
    left--;
  }
  return out;
}

/// The lines a group shows: simplified or pairwise, by the group's setting.
List<Transfer> groupTransfers(
  Group group,
  List<Member> members,
  List<Expense> expenses,
  List<Settlement> settlements,
) {
  if (group.simplifyDebts) {
    return simplifyDebts(netBalances(
      memberIds: members.map((m) => m.id),
      expenses: expenses,
      settlements: settlements,
    ));
  }
  return pairwiseDebts(expenses: expenses, settlements: settlements);
}
