import 'package:flutter_test/flutter_test.dart';
import 'package:splityaar/core/balances.dart';
import 'package:splityaar/data/models.dart';

Expense exp(String id, Map<String, int> paid, Map<String, int> owed,
        {bool deleted = false}) =>
    Expense(
      id: id,
      title: id,
      amountPaise: paid.values.reduce((a, b) => a + b),
      date: 0,
      paidBy: paid,
      owedBy: owed,
      splitMode: SplitMode.exact,
      createdBy: 'u',
      createdAt: 0,
      deleted: deleted,
    );

Settlement pay(String from, String to, int amount, SettlementStatus status) =>
    Settlement(
      id: '$from$to$amount$status',
      fromMember: from,
      toMember: to,
      amountPaise: amount,
      method: SettlementMethod.upi,
      status: status,
      claimedBy: 'u',
      createdAt: 0,
    );

void main() {
  const ids = ['a', 'b', 'c'];

  test('net balances add to zero and skip deleted expenses', () {
    final net = netBalances(memberIds: ids, expenses: [
      exp('rent', {'a': 30000}, {'a': 10000, 'b': 10000, 'c': 10000}),
      exp('gone', {'b': 99900}, {'a': 99900}, deleted: true),
    ], settlements: []);
    expect(net, {'a': 20000, 'b': -10000, 'c': -10000});
    expect(net.values.reduce((x, y) => x + y), 0);
  });

  test('only confirmed payments move balances', () {
    final expenses = [
      exp('rent', {'a': 30000}, {'a': 10000, 'b': 10000, 'c': 10000}),
    ];
    final claimed = netBalances(
        memberIds: ids,
        expenses: expenses,
        settlements: [pay('b', 'a', 10000, SettlementStatus.claimed)]);
    expect(claimed['b'], -10000);
    final confirmed = netBalances(
        memberIds: ids,
        expenses: expenses,
        settlements: [pay('b', 'a', 10000, SettlementStatus.confirmed)]);
    expect(confirmed, {'a': 10000, 'b': 0, 'c': -10000});
  });

  test('a chain simplifies to one payment', () {
    // b owes a 100, c owes b 100 -> c pays a directly.
    final net = netBalances(memberIds: ids, expenses: [
      exp('x', {'a': 10000}, {'b': 10000}),
      exp('y', {'b': 10000}, {'c': 10000}),
    ], settlements: []);
    expect(simplifyDebts(net), [const Transfer('c', 'a', 10000)]);
  });

  test('simplified lines never exceed n-1 and clear every balance', () {
    final net = {'a': 5000, 'b': 2500, 'c': -1000, 'd': -6500};
    final t = simplifyDebts(net);
    expect(t.length, lessThanOrEqualTo(3));
    final after = Map.of(net);
    for (final x in t) {
      after[x.from] = after[x.from]! + x.amount;
      after[x.to] = after[x.to]! - x.amount;
    }
    expect(after.values.every((v) => v == 0), isTrue);
  });

  test('pairwise keeps who owes whom, netted per pair', () {
    final t = pairwiseDebts(expenses: [
      exp('x', {'a': 10000}, {'b': 10000}),
      exp('y', {'b': 10000}, {'c': 10000}),
      exp('z', {'b': 4000}, {'a': 4000}),
    ], settlements: []);
    expect(t, containsAll([
      const Transfer('b', 'a', 6000),
      const Transfer('c', 'b', 10000),
    ]));
    expect(t.length, 2);
  });

  test('pairwise splits a share between several payers', () {
    final t = pairwiseDebts(expenses: [
      exp('dinner', {'a': 6000, 'b': 3000}, {'a': 3000, 'b': 3000, 'c': 3000}),
    ], settlements: []);
    expect(t, containsAll([
      const Transfer('c', 'a', 2000),
      const Transfer('c', 'b', 1000),
      const Transfer('b', 'a', 1000),
    ]));
  });

  test('expenses that do not add up are ignored', () {
    final ok = exp('ok', {'a': 300}, {'a': 100, 'b': 100, 'c': 100});
    final short = exp('short', {'a': 300}, {'b': 100}); // owed adds to 100
    final negative = exp('neg', {'a': 300}, {'b': 400, 'c': -100});
    expect(countsInBalances(ok), isTrue);
    expect(countsInBalances(short), isFalse);
    expect(countsInBalances(negative), isFalse);
    final net = netBalances(
        memberIds: ['a', 'b', 'c'],
        expenses: [ok, short, negative],
        settlements: [pay('b', 'a', -500, SettlementStatus.confirmed)]);
    expect(net, {'a': 200, 'b': -100, 'c': -100});
  });
}
