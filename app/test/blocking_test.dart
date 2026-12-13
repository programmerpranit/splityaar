import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splityaar/data/models.dart';
import 'package:splityaar/data/providers.dart';

void main() {
  const g = Group(
    id: 'g1',
    name: 'Flat',
    type: GroupType.flat,
    colorKey: 'teal',
    memberUids: ['me', 'troll'],
    createdBy: 'me',
    createdAt: 0,
    inviteCode: 'c',
  );
  const members = [
    Member(id: 'mMe', name: 'Riya', uid: 'me'),
    Member(id: 'mTroll', name: 'Rude name', uid: 'troll'),
    Member(id: 'mGhost', name: 'Kabir'),
  ];
  Expense exp(String id, String by, String payer) => Expense(
        id: id,
        title: 'Title by $by',
        note: 'Note by $by',
        amountPaise: 30000,
        date: 0,
        paidBy: {payer: 30000},
        owedBy: const {'mMe': 10000, 'mTroll': 10000, 'mGhost': 10000},
        splitMode: SplitMode.equal,
        createdBy: by,
        createdAt: 0,
      );

  const key = (groupId: 'g1', uid: 'me');

  Future<ProviderContainer> container() async {
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      groupProvider.overrideWith((ref, id) => Stream.value(g)),
      membersProvider.overrideWith((ref, id) => Stream.value(members)),
      expensesProvider.overrideWith((ref, id) => Stream.value(
          [exp('e1', 'me', 'mMe'), exp('e2', 'troll', 'mTroll')])),
      settlementsProvider.overrideWith((ref, id) => Stream.value(const [])),
    ]);
    addTearDown(c.dispose);
    // Keep the group view (and the streams it watches) alive.
    c.listen(groupViewProvider(key), (_, _) {});
    for (final p in [
      groupProvider('g1'),
      membersProvider('g1'),
      expensesProvider('g1'),
      settlementsProvider('g1'),
    ]) {
      await c.read(p.future);
    }
    return c;
  }

  test('blocking hides a member\'s name and content, balances unchanged',
      () async {
    SharedPreferences.setMockInitialValues({});
    final c = await container();
    final before = c.read(groupViewProvider(key)).value!;
    expect(before.nameOf('mTroll'), 'Rude name');

    c.read(blockedProvider.notifier).setBlocked('troll', true);
    final after = c.read(groupViewProvider(key)).value!;
    expect(after.nameOf('mTroll'), 'Blocked member');
    final e2 = after.expenses.firstWhere((e) => e.id == 'e2');
    expect(e2.title, 'Hidden (blocked member)');
    expect(e2.note, isEmpty);
    expect(after.expenses.firstWhere((e) => e.id == 'e1').title,
        'Title by me');
    expect(after.nameOf('mGhost'), 'Kabir');
    expect(after.net, before.net);

    // Saved on the phone, and undone by unblocking.
    expect((await SharedPreferences.getInstance()).getStringList('blockedUids'),
        ['troll']);
    c.read(blockedProvider.notifier).setBlocked('troll', false);
    expect(c.read(groupViewProvider(key)).value!.nameOf('mTroll'), 'Rude name');
  });
}
