import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../core/ids.dart';
import '../../core/money.dart';
import '../../core/recurring.dart';
import '../../data/auth.dart';
import '../../data/models.dart';
import '../../data/repository.dart';

/// [Repository] on Cloud Firestore. The only file that knows the Firestore
/// layout; see MIGRATION.md for moving to another backend.
///
/// Writes are fired without waiting for the server: Firestore applies them to
/// the local cache straight away and syncs when the phone is back online, so
/// adding an expense on a trip with no signal just works. Errors (a rules
/// rejection, say) are logged rather than blocking the screen.
class FirestoreRepository implements Repository {
  FirestoreRepository(this.db);
  final FirebaseFirestore db;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  CollectionReference<Map<String, dynamic>> get _groups =>
      db.collection('groups');
  CollectionReference<Map<String, dynamic>> _members(String g) =>
      _groups.doc(g).collection('members');
  CollectionReference<Map<String, dynamic>> _expenses(String g) =>
      _groups.doc(g).collection('expenses');
  CollectionReference<Map<String, dynamic>> _settlements(String g) =>
      _groups.doc(g).collection('settlements');
  CollectionReference<Map<String, dynamic>> _activity(String g) =>
      _groups.doc(g).collection('activity');
  CollectionReference<Map<String, dynamic>> get _invites =>
      db.collection('invites');

  void _fire(Future<void> f, String what) {
    unawaited(f.catchError((Object e) {
      debugPrint('SplitYaar write failed ($what): $e');
    }));
  }

  void _log(WriteBatch b, String groupId, String kind, String uid,
      String byName, String text,
      {String? ref}) {
    b.set(_activity(groupId).doc(newId()), {
      'kind': kind,
      'byUid': uid,
      'byName': byName,
      'at': _now,
      'text': text,
      'ref': ref,
    });
  }

  // ---------- reads ----------

  @override
  Stream<List<Group>> watchMyGroups(String uid) => _groups
      .where('memberUids', arrayContains: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Group.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Stream<Group?> watchGroup(String id) => _groups.doc(id).snapshots().map(
      (d) => d.exists ? Group.fromMap(d.id, d.data()!) : null);

  @override
  Stream<List<Member>> watchMembers(String groupId) =>
      _members(groupId).snapshots().map((s) =>
          s.docs.map((d) => Member.fromMap(d.id, d.data())).toList()
            ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt)));

  @override
  Stream<List<Expense>> watchExpenses(String groupId) => _expenses(groupId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Expense.fromMap(d.id, d.data())).toList());

  @override
  Stream<List<Settlement>> watchSettlements(String groupId) =>
      _settlements(groupId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) =>
              s.docs.map((d) => Settlement.fromMap(d.id, d.data())).toList());

  @override
  Stream<List<Activity>> watchActivity(String groupId) => _activity(groupId)
      .orderBy('at', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map((d) => Activity.fromMap(d.id, d.data())).toList());

  // ---------- groups ----------

  /// Creates a group with the creator as its first member. Returns the id.
  @override
  String createGroup({
    required String uid,
    required String myName,
    String? myUpiId,
    required String name,
    required GroupType type,
    required String colorKey,
    List<String> ghostNames = const [],
  }) {
    final groupRef = _groups.doc(newId());
    final code = newInviteCode();
    final b = db.batch();
    b.set(groupRef, {
      'name': name,
      'type': type.name,
      'colorKey': colorKey,
      'memberUids': [uid],
      'createdBy': uid,
      'createdAt': _now,
      'inviteCode': code,
      'simplifyDebts': true,
    });
    b.set(_invites.doc(code), {
      'groupId': groupRef.id,
      'groupName': name,
      'invitedBy': myName,
      'createdBy': uid,
    });
    b.set(_members(groupRef.id).doc(newId()), {
      'name': myName,
      'uid': uid,
      'upiId': myUpiId,
      'joinedAt': _now,
      'left': false,
    });
    var i = 1;
    for (final ghost in ghostNames.where((n) => n.trim().isNotEmpty)) {
      b.set(_members(groupRef.id).doc(newId()), {
        'name': ghost.trim(),
        'uid': null,
        'upiId': null,
        'joinedAt': _now + i++,
        'left': false,
      });
    }
    _log(b, groupRef.id, 'group_created', uid, myName, 'created the group');
    _fire(b.commit(), 'createGroup');
    return groupRef.id;
  }

  @override
  void updateGroup(Group g, String uid, String byName,
      {String? name, String? colorKey, bool? simplifyDebts}) {
    final b = db.batch();
    b.update(_groups.doc(g.id), {
      'name': ?name,
      'colorKey': ?colorKey,
      'simplifyDebts': ?simplifyDebts,
    });
    if (name != null && name != g.name) {
      b.update(_invites.doc(g.inviteCode), {'groupName': name});
    }
    _log(b, g.id, 'group_edited', uid, byName, 'changed group settings');
    _fire(b.commit(), 'updateGroup');
  }

  /// Makes a fresh invite link and retires the old one.
  @override
  void resetInvite(Group g, String uid, String byName) {
    final code = newInviteCode();
    final b = db.batch();
    b.set(_invites.doc(code), {
      'groupId': g.id,
      'groupName': g.name,
      'invitedBy': byName,
      'createdBy': uid,
    });
    b.update(_groups.doc(g.id), {'inviteCode': code});
    b.delete(_invites.doc(g.inviteCode));
    _log(b, g.id, 'group_edited', uid, byName, 'made a new invite link');
    _fire(b.commit(), 'resetInvite');
  }

  // ---------- joining ----------

  /// Looks up an invite. Needs the network the first time.
  @override
  Future<Invite?> lookupInvite(String code) async {
    final d = await _invites.doc(code.trim().toLowerCase()).get();
    return d.exists ? Invite.fromMap(d.id, d.data()!) : null;
  }

  /// Adds the signed-in user to the group's member list. The rules check
  /// that [code] is a live invite for this group.
  @override
  Future<void> joinGroup(Invite invite, String uid) async {
    final ref = _groups.doc(invite.groupId);
    try {
      // Already in? Then there's nothing to do (and the rules would refuse
      // a second join).
      final g = await ref.get(const GetOptions(source: Source.server));
      final uids = (g.data()?['memberUids'] as List?) ?? const [];
      if (uids.contains(uid)) return;
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
    await ref.update({
      'memberUids': FieldValue.arrayUnion([uid]),
      'lastJoinCode': invite.code,
    });
  }

  /// Takes over a spot someone added before this person joined.
  @override
  void claimMember(String groupId, Member m, String uid, String? upiId) {
    final b = db.batch();
    b.update(_members(groupId).doc(m.id), {
      'uid': uid,
      if (upiId != null && upiId.isNotEmpty) 'upiId': upiId,
    });
    _log(b, groupId, 'member_joined', uid, m.name, 'joined the group');
    _fire(b.commit(), 'claimMember');
  }

  @override
  void addSelfAsMember(String groupId, String uid, String name, String? upiId) {
    final b = db.batch();
    b.set(_members(groupId).doc(newId()), {
      'name': name,
      'uid': uid,
      'upiId': upiId,
      'joinedAt': _now,
      'left': false,
    });
    _log(b, groupId, 'member_joined', uid, name, 'joined the group');
    _fire(b.commit(), 'addSelfAsMember');
  }

  /// Adds someone who hasn't joined yet (a "ghost" member).
  @override
  void addGhostMember(String groupId, String name, String uid, String byName) {
    final b = db.batch();
    b.set(_members(groupId).doc(newId()), {
      'name': name,
      'uid': null,
      'upiId': null,
      'joinedAt': _now,
      'left': false,
    });
    _log(b, groupId, 'member_added', uid, byName, 'added $name');
    _fire(b.commit(), 'addGhostMember');
  }

  @override
  void updateMyMember(String groupId, Member me, {String? name, String? upiId}) {
    _fire(
      _members(groupId).doc(me.id).update({
        'name': ?name,
        if (upiId != null) 'upiId': upiId.trim().isEmpty ? null : upiId.trim(),
      }),
      'updateMyMember',
    );
  }

  /// Leaving keeps the member's history (their expenses still count) but
  /// removes the group from their list.
  @override
  Future<void> leaveGroup(Group g, Member me, String uid) async {
    final b = db.batch();
    b.update(_members(g.id).doc(me.id), {'left': true});
    _log(b, g.id, 'member_left', uid, me.name, 'left the group');
    await b.commit();
    await _groups.doc(g.id).update({
      'memberUids': FieldValue.arrayRemove([uid]),
    });
  }

  // ---------- reminders ----------

  /// An in-app nudge: an activity entry the other member sees as a banner
  /// the next time they open the group. Free tier, so no push yet.
  @override
  void remind(String groupId, Member to, int amountPaise, String uid,
      String byName) {
    final b = db.batch();
    b.set(_activity(groupId).doc(newId()), {
      'kind': 'reminder',
      'byUid': uid,
      'byName': byName,
      'at': _now,
      'text': 'asked ${to.name} to settle ${formatPaise(amountPaise)}',
      'ref': to.id,
      'amountPaise': amountPaise,
    });
    _fire(b.commit(), 'remind');
  }

  // ---------- your data ----------

  Future<List<String>> _myGroupIds(String uid) async {
    final q = await _groups
        .where('memberUids', arrayContains: uid)
        .get(const GetOptions(source: Source.server));
    return q.docs.map((d) => d.id).toList();
  }

  Map<String, dynamic> _plain(Map<String, dynamic> m) => m.map((k, v) =>
      MapEntry(k, v is Timestamp ? v.millisecondsSinceEpoch : v));

  /// Everything SplitYaar keeps about the groups you're in, as JSON-ready
  /// maps, for "Download my data".
  @override
  Future<Map<String, dynamic>> exportMyData(AppUser user) async {
    final groups = <Map<String, dynamic>>[];
    for (final gid in await _myGroupIds(user.uid)) {
      final g = await _groups.doc(gid).get();
      Future<List<Map<String, dynamic>>> all(
              CollectionReference<Map<String, dynamic>> c) async =>
          (await c.get())
              .docs
              .map((d) => {'id': d.id, ..._plain(d.data())})
              .toList();
      groups.add({
        'id': gid,
        ..._plain(g.data() ?? const {}),
        'members': await all(_members(gid)),
        'expenses': await all(_expenses(gid)),
        'settlements': await all(_settlements(gid)),
        'activity': await all(_activity(gid)),
      });
    }
    return {
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'account': {
        'uid': user.uid,
        'name': user.displayName,
        'email': user.email,
        'guest': user.isGuest,
      },
      'groups': groups,
    };
  }

  /// Reports go to a collection only the developer can read (Firebase
  /// console); see docs/store/release-checklist.md, "Reports".
  @override
  Future<void> report({
    required String uid,
    required String groupId,
    String? expenseId,
    String? memberId,
    required String reason,
    String note = '',
  }) =>
      db.collection('reports').doc(newId()).set({
        'byUid': uid,
        'groupId': groupId,
        'expenseId': ?expenseId,
        'memberId': ?memberId,
        'reason': reason,
        'note': note.trim(),
        'at': _now,
        'status': 'open',
      });

  /// Takes you out of every group before the account itself is deleted.
  /// Your member row stays so everyone else's balances still add up, but
  /// it is renamed and loses its UPI ID, and your activity entries are
  /// renamed too.
  @override
  Future<void> forgetMe(String uid, {String deletedName = 'Deleted user'}) async {
    for (final gid in await _myGroupIds(uid)) {
      final mine = await _members(gid).where('uid', isEqualTo: uid).get();
      final acts = await _activity(gid).where('byUid', isEqualTo: uid).get();
      final writes = <void Function(WriteBatch)>[
        for (final m in mine.docs)
          (b) => b.update(m.reference,
              {'name': deletedName, 'upiId': null, 'left': true}),
        for (final a in acts.docs)
          (b) => b.update(a.reference, {'byName': deletedName}),
      ];
      for (var i = 0; i < writes.length; i += 400) {
        final b = db.batch();
        for (final w in writes.skip(i).take(400)) {
          w(b);
        }
        await b.commit();
      }
      final b = db.batch();
      _log(b, gid, 'member_left', uid, deletedName, 'deleted their account');
      await b.commit();
      await _groups.doc(gid).update({
        'memberUids': FieldValue.arrayRemove([uid]),
      });
    }
  }

  // ---------- expenses ----------

  @override
  String addExpense(String groupId, Expense e, String uid, String byName) {
    final ref = _expenses(groupId).doc(e.id.isEmpty ? newId() : e.id);
    final b = db.batch();
    b.set(ref, e.copyWith(createdBy: uid, createdAt: _now).toMap());
    _log(b, groupId, 'expense_added', uid, byName, 'added ${e.title}',
        ref: ref.id);
    _fire(b.commit(), 'addExpense');
    return ref.id;
  }

  @override
  void updateExpense(String groupId, Expense e, String uid, String byName) {
    final b = db.batch();
    b.set(_expenses(groupId).doc(e.id),
        e.copyWith(updatedBy: uid, updatedAt: _now).toMap());
    _log(b, groupId, 'expense_edited', uid, byName, 'edited ${e.title}',
        ref: e.id);
    _fire(b.commit(), 'updateExpense');
  }

  /// Soft delete, so the activity log can offer undo.
  @override
  void setExpenseDeleted(
      String groupId, Expense e, bool deleted, String uid, String byName) {
    final b = db.batch();
    b.update(_expenses(groupId).doc(e.id), {
      'deleted': deleted,
      'updatedBy': uid,
      'updatedAt': _now,
    });
    _log(
      b,
      groupId,
      deleted ? 'expense_deleted' : 'expense_restored',
      uid,
      byName,
      deleted ? 'deleted ${e.title}' : 'restored ${e.title}',
      ref: e.id,
    );
    _fire(b.commit(), 'setExpenseDeleted');
  }

  /// Adds this month's copy of every monthly expense that doesn't have one
  /// yet. Copies get a fixed id per month, so two phones doing this at once
  /// can't create duplicates.
  @override
  void addDueRecurring(
      String groupId, List<Expense> all, String uid, String byName) {
    for (final due in dueRecurringCopies(all, DateTime.now())) {
      final t = due.template;
      final copy = due.copy;
      final copyId = copy.id;
      final b = db.batch();
      b.set(_expenses(groupId).doc(copyId),
          copy.copyWith(createdBy: uid, createdAt: _now).toMap());
      // The older copy stops repeating; the new one carries it on.
      b.update(_expenses(groupId).doc(t.id), {
        'repeatMonthly': false,
        'updatedBy': uid,
        'updatedAt': _now,
      });
      _log(b, groupId, 'expense_added', uid, byName,
          'added this month\'s ${t.title}',
          ref: copyId);
      _fire(b.commit(), 'addDueRecurring');
    }
  }

  // ---------- settle up ----------

  @override
  String claimPayment({
    required String groupId,
    required String fromMember,
    required String toMember,
    required int amountPaise,
    required SettlementMethod method,
    required String uid,
    required String byName,
    required String toName,
  }) {
    final ref = _settlements(groupId).doc(newId());
    final b = db.batch();
    b.set(ref, {
      'fromMember': fromMember,
      'toMember': toMember,
      'amountPaise': amountPaise,
      'method': method.name,
      'status': SettlementStatus.claimed.name,
      'claimedBy': uid,
      'createdAt': _now,
      'resolvedBy': null,
      'resolvedAt': null,
    });
    _log(b, groupId, 'payment_claimed', uid, byName,
        'says they paid $toName (${method == SettlementMethod.cash ? 'cash' : 'UPI'})',
        ref: ref.id);
    _fire(b.commit(), 'claimPayment');
    return ref.id;
  }

  @override
  void resolvePayment(String groupId, Settlement s, SettlementStatus status,
      String uid, String byName) {
    final b = db.batch();
    b.update(_settlements(groupId).doc(s.id), {
      'status': status.name,
      'resolvedBy': uid,
      'resolvedAt': _now,
    });
    final kind = switch (status) {
      SettlementStatus.confirmed => 'payment_confirmed',
      SettlementStatus.disputed => 'payment_disputed',
      SettlementStatus.cancelled => 'payment_cancelled',
      SettlementStatus.claimed => 'payment_claimed',
    };
    final text = switch (status) {
      SettlementStatus.confirmed => 'confirmed a payment',
      SettlementStatus.disputed => 'said a payment didn\'t arrive',
      SettlementStatus.cancelled => 'took back a payment',
      SettlementStatus.claimed => 'reopened a payment',
    };
    _log(b, groupId, kind, uid, byName, text, ref: s.id);
    _fire(b.commit(), 'resolvePayment');
  }

  // ---------- push devices ----------

  CollectionReference<Map<String, dynamic>> _devices(String uid) =>
      db.collection('users').doc(uid).collection('devices');

  @override
  Future<void> saveDevice(String uid, String token,
          {required String lang, required String platform}) =>
      _devices(uid).doc(token).set({
        'lang': lang,
        'platform': platform,
        'updatedAt': _now,
      });

  @override
  Future<void> removeDevice(String uid, String token) =>
      _devices(uid).doc(token).delete();

  @override
  Future<void> removeAllDevices(String uid) async {
    for (final d in (await _devices(uid).get()).docs) {
      await d.reference.delete();
    }
  }

  // ---------- sync ----------

  @override
  Future<void> whenSynced() => db.waitForPendingWrites();
}
