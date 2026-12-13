import 'auth.dart';
import 'models.dart';

/// Everything the app reads and writes, as plain Dart.
///
/// Screens and domain code only ever see this interface and the models in
/// models.dart. Today it runs on Firestore
/// (lib/backend/firebase/firestore_repository.dart). To move to another
/// backend, write one class that implements this and swap it in
/// lib/backend/. See MIGRATION.md.
///
/// The verbs are about the app ("claim a payment"), not about storage, so
/// each maps to one API call on a custom server. Methods that return void
/// are fire-and-forget: they must update the local view at once and sync
/// later, because people add expenses on trips with no signal.
/// Why someone reports content. Keys of the 'reason_*' strings.
const reportReasons = ['offensive', 'harassment', 'spam', 'fraud', 'other'];

abstract interface class Repository {
  // ---------- reads (live, local first) ----------
  Stream<List<Group>> watchMyGroups(String uid);
  Stream<Group?> watchGroup(String id);
  Stream<List<Member>> watchMembers(String groupId);
  Stream<List<Expense>> watchExpenses(String groupId);
  Stream<List<Settlement>> watchSettlements(String groupId);
  Stream<List<Activity>> watchActivity(String groupId);

  // ---------- groups and members ----------
  /// Creates a group with the creator as its first member. Returns its id.
  String createGroup({
    required String uid,
    required String myName,
    String? myUpiId,
    required String name,
    required GroupType type,
    required String colorKey,
    List<String> ghostNames,
  });
  void updateGroup(Group g, String uid, String byName,
      {String? name, String? colorKey, bool? simplifyDebts});
  void resetInvite(Group g, String uid, String byName);
  Future<Invite?> lookupInvite(String code);
  Future<void> joinGroup(Invite invite, String uid);
  void claimMember(String groupId, Member m, String uid, String? upiId);
  void addSelfAsMember(String groupId, String uid, String name, String? upiId);
  void addGhostMember(String groupId, String name, String uid, String byName);
  void updateMyMember(String groupId, Member me, {String? name, String? upiId});
  Future<void> leaveGroup(Group g, Member me, String uid);

  // ---------- expenses ----------
  /// Returns the expense id (a new UUID when [e] has none).
  String addExpense(String groupId, Expense e, String uid, String byName);
  void updateExpense(String groupId, Expense e, String uid, String byName);
  void setExpenseDeleted(
      String groupId, Expense e, bool deleted, String uid, String byName);
  void addDueRecurring(
      String groupId, List<Expense> all, String uid, String byName);

  // ---------- settling up ----------
  /// Returns the settlement id.
  String claimPayment({
    required String groupId,
    required String fromMember,
    required String toMember,
    required int amountPaise,
    required SettlementMethod method,
    required String uid,
    required String byName,
    required String toName,
  });
  void resolvePayment(String groupId, Settlement s, SettlementStatus status,
      String uid, String byName);
  void remind(
      String groupId, Member to, int amountPaise, String uid, String byName);

  // ---------- safety ----------
  /// Sends a report about a group, an expense or a member to the developer
  /// for review. [reason] is one of [reportReasons].
  Future<void> report({
    required String uid,
    required String groupId,
    String? expenseId,
    String? memberId,
    required String reason,
    String note,
  });

  // ---------- your data ----------
  Future<Map<String, dynamic>> exportMyData(AppUser user);
  Future<void> forgetMe(String uid, {String deletedName});

  // ---------- push devices ----------
  Future<void> saveDevice(String uid, String token,
      {required String lang, required String platform});
  Future<void> removeDevice(String uid, String token);
  Future<void> removeAllDevices(String uid);

  /// Completes when local changes have reached the server.
  Future<void> whenSynced();
}
