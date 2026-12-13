/// Plain data classes, with no backend types. Times are milliseconds since
/// the epoch (ints), amounts are paise (ints), so the app, the web page,
/// the rules and any future backend read the same numbers.
library;

enum GroupType { flat, trip, other }

enum SplitMode { equal, exact, shares, percent }

enum SettlementMethod { upi, cash }

enum SettlementStatus { claimed, confirmed, disputed, cancelled }

T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) =>
    values.firstWhere((v) => v.name == raw, orElse: () => fallback);

Map<String, int> _intMap(Object? raw) => raw is Map
    ? {for (final e in raw.entries) e.key as String: (e.value as num).toInt()}
    : {};

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.type,
    required this.colorKey,
    required this.memberUids,
    required this.createdBy,
    required this.createdAt,
    required this.inviteCode,
    this.simplifyDebts = true,
  });

  final String id;
  final String name;
  final GroupType type;
  final String colorKey;
  final List<String> memberUids;
  final String createdBy;
  final int createdAt;
  final String inviteCode;
  final bool simplifyDebts;

  factory Group.fromMap(String id, Map<String, dynamic> m) => Group(
        id: id,
        name: m['name'] as String? ?? '',
        type: _enum(GroupType.values, m['type'], GroupType.other),
        colorKey: m['colorKey'] as String? ?? 'teal',
        memberUids: List<String>.from(m['memberUids'] as List? ?? const []),
        createdBy: m['createdBy'] as String? ?? '',
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        inviteCode: m['inviteCode'] as String? ?? '',
        simplifyDebts: m['simplifyDebts'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type.name,
        'colorKey': colorKey,
        'memberUids': memberUids,
        'createdBy': createdBy,
        'createdAt': createdAt,
        'inviteCode': inviteCode,
        'simplifyDebts': simplifyDebts,
      };
}

/// A person in a group. [uid] is null for a "ghost" member someone added
/// before they joined; whoever opens the invite can claim that spot.
class Member {
  const Member({
    required this.id,
    required this.name,
    this.uid,
    this.upiId,
    this.joinedAt = 0,
    this.left = false,
  });

  final String id;
  final String name;
  final String? uid;
  final String? upiId;
  final int joinedAt;
  final bool left;

  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  factory Member.fromMap(String id, Map<String, dynamic> m) => Member(
        id: id,
        name: m['name'] as String? ?? '',
        uid: m['uid'] as String?,
        upiId: (m['upiId'] as String?)?.trim().isEmpty ?? true
            ? null
            : m['upiId'] as String,
        joinedAt: (m['joinedAt'] as num?)?.toInt() ?? 0,
        left: m['left'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'uid': uid,
        'upiId': upiId,
        'joinedAt': joinedAt,
        'left': left,
      };
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.date,
    required this.paidBy,
    required this.owedBy,
    required this.splitMode,
    required this.createdBy,
    required this.createdAt,
    this.splitInput = const {},
    this.currency = 'INR',
    this.originalAmount,
    this.rate,
    this.note = '',
    this.repeatMonthly = false,
    this.recurringOf,
    this.updatedBy,
    this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final String title;

  /// Total in INR paise. Always equals the sum of [paidBy] and of [owedBy].
  final int amountPaise;
  final int date;

  /// member id -> paise that member paid.
  final Map<String, int> paidBy;

  /// member id -> paise that member's share is.
  final Map<String, int> owedBy;
  final SplitMode splitMode;

  /// What was typed for the split (shares, basis points or paise), kept so
  /// the expense can be edited the same way it was entered.
  final Map<String, int> splitInput;
  final String currency;

  /// Amount in the foreign currency's minor units (cents, satang...).
  final int? originalAmount;

  /// 1 unit of [currency] = [rate] rupees.
  final double? rate;
  final String note;
  final bool repeatMonthly;
  final String? recurringOf;
  final String createdBy;
  final int createdAt;
  final String? updatedBy;
  final int? updatedAt;
  final bool deleted;

  bool get isForeign => currency != 'INR';

  factory Expense.fromMap(String id, Map<String, dynamic> m) => Expense(
        id: id,
        title: m['title'] as String? ?? '',
        amountPaise: (m['amountPaise'] as num?)?.toInt() ?? 0,
        date: (m['date'] as num?)?.toInt() ?? 0,
        paidBy: _intMap(m['paidBy']),
        owedBy: _intMap(m['owedBy']),
        splitMode: _enum(SplitMode.values, m['splitMode'], SplitMode.equal),
        splitInput: _intMap(m['splitInput']),
        currency: m['currency'] as String? ?? 'INR',
        originalAmount: (m['originalAmount'] as num?)?.toInt(),
        rate: (m['rate'] as num?)?.toDouble(),
        note: m['note'] as String? ?? '',
        repeatMonthly: m['repeatMonthly'] as bool? ?? false,
        recurringOf: m['recurringOf'] as String?,
        createdBy: m['createdBy'] as String? ?? '',
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        updatedBy: m['updatedBy'] as String?,
        updatedAt: (m['updatedAt'] as num?)?.toInt(),
        deleted: m['deleted'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'amountPaise': amountPaise,
        'date': date,
        'paidBy': paidBy,
        'owedBy': owedBy,
        'splitMode': splitMode.name,
        'splitInput': splitInput,
        'currency': currency,
        'originalAmount': originalAmount,
        'rate': rate,
        'note': note,
        'repeatMonthly': repeatMonthly,
        'recurringOf': recurringOf,
        'createdBy': createdBy,
        'createdAt': createdAt,
        'updatedBy': updatedBy,
        'updatedAt': updatedAt,
        'deleted': deleted,
      };

  Expense copyWith({
    String? id,
    String? title,
    String? note,
    int? date,
    bool? deleted,
    bool? repeatMonthly,
    String? recurringOf,
    String? createdBy,
    int? createdAt,
    String? updatedBy,
    int? updatedAt,
  }) =>
      Expense(
        id: id ?? this.id,
        title: title ?? this.title,
        amountPaise: amountPaise,
        date: date ?? this.date,
        paidBy: paidBy,
        owedBy: owedBy,
        splitMode: splitMode,
        splitInput: splitInput,
        currency: currency,
        originalAmount: originalAmount,
        rate: rate,
        note: note ?? this.note,
        repeatMonthly: repeatMonthly ?? this.repeatMonthly,
        recurringOf: recurringOf ?? this.recurringOf,
        createdBy: createdBy ?? this.createdBy,
        createdAt: createdAt ?? this.createdAt,
        updatedBy: updatedBy ?? this.updatedBy,
        updatedAt: updatedAt ?? this.updatedAt,
        deleted: deleted ?? this.deleted,
      );
}

/// A payment between two members. Someone claims it ("I paid"), and the
/// balance only moves once the person who got the money confirms.
class Settlement {
  const Settlement({
    required this.id,
    required this.fromMember,
    required this.toMember,
    required this.amountPaise,
    required this.method,
    required this.status,
    required this.claimedBy,
    required this.createdAt,
    this.resolvedBy,
    this.resolvedAt,
  });

  final String id;
  final String fromMember;
  final String toMember;
  final int amountPaise;
  final SettlementMethod method;
  final SettlementStatus status;
  final String claimedBy; // uid
  final int createdAt;
  final String? resolvedBy;
  final int? resolvedAt;

  factory Settlement.fromMap(String id, Map<String, dynamic> m) => Settlement(
        id: id,
        fromMember: m['fromMember'] as String? ?? '',
        toMember: m['toMember'] as String? ?? '',
        amountPaise: (m['amountPaise'] as num?)?.toInt() ?? 0,
        method: _enum(SettlementMethod.values, m['method'], SettlementMethod.upi),
        status:
            _enum(SettlementStatus.values, m['status'], SettlementStatus.claimed),
        claimedBy: m['claimedBy'] as String? ?? '',
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        resolvedBy: m['resolvedBy'] as String?,
        resolvedAt: (m['resolvedAt'] as num?)?.toInt(),
      );

  Map<String, dynamic> toMap() => {
        'fromMember': fromMember,
        'toMember': toMember,
        'amountPaise': amountPaise,
        'method': method.name,
        'status': status.name,
        'claimedBy': claimedBy,
        'createdAt': createdAt,
        'resolvedBy': resolvedBy,
        'resolvedAt': resolvedAt,
      };
}

/// One line in a group's history: who did what, and when.
class Activity {
  const Activity({
    required this.id,
    required this.kind,
    required this.byUid,
    required this.byName,
    required this.at,
    required this.text,
    this.ref,
    this.amountPaise,
  });

  final String id;

  /// expense_added, expense_edited, expense_deleted, expense_restored,
  /// payment_claimed, payment_confirmed, payment_disputed, payment_cancelled,
  /// member_joined, member_added, member_left, group_edited, reminder
  final String kind;
  final String byUid;
  final String byName;
  final int at;
  final String text;

  /// The expense or settlement id this is about, for undo and links.
  /// For a reminder, the id of the member being reminded.
  final String? ref;

  /// For a reminder, how much was owed when it was sent.
  final int? amountPaise;

  factory Activity.fromMap(String id, Map<String, dynamic> m) => Activity(
        id: id,
        kind: m['kind'] as String? ?? '',
        byUid: m['byUid'] as String? ?? '',
        byName: m['byName'] as String? ?? '',
        at: (m['at'] as num?)?.toInt() ?? 0,
        text: m['text'] as String? ?? '',
        ref: m['ref'] as String?,
        amountPaise: (m['amountPaise'] as num?)?.toInt(),
      );

  Map<String, dynamic> toMap() => {
        'kind': kind,
        'byUid': byUid,
        'byName': byName,
        'at': at,
        'text': text,
        'ref': ref,
      };
}

/// Public lookup doc at invites/{code}. Holds only what the join page needs
/// before someone is a member.
class Invite {
  const Invite({
    required this.code,
    required this.groupId,
    required this.groupName,
    required this.invitedBy,
  });
  final String code;
  final String groupId;
  final String groupName;
  final String invitedBy;

  factory Invite.fromMap(String code, Map<String, dynamic> m) => Invite(
        code: code,
        groupId: m['groupId'] as String? ?? '',
        groupName: m['groupName'] as String? ?? '',
        invitedBy: m['invitedBy'] as String? ?? '',
      );
}
