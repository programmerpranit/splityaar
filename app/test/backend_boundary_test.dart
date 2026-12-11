import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:splityaar/core/ids.dart';
import 'package:splityaar/core/recurring.dart';
import 'package:splityaar/data/models.dart';

void main() {
  test('only lib/backend/ talks to Firebase', () {
    final sdk = RegExp(
        r'''^import\s+['"]package:(firebase_\w+|cloud_firestore|google_sign_in|sign_in_with_apple)/''',
        multiLine: true);
    final leaks = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final p = f.path.replaceAll('\\', '/');
      if (p.startsWith('lib/backend/') || p == 'lib/firebase_options.dart') {
        continue;
      }
      if (sdk.hasMatch(f.readAsStringSync())) leaks.add(p);
    }
    expect(leaks, isEmpty,
        reason: 'Use Repository, AuthService or PushService instead');
  });

  test('ids are UUID v4 and unique', () {
    final v4 = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final ids = List.generate(500, (_) => newId());
    expect(ids.every(v4.hasMatch), isTrue);
    expect(ids.toSet().length, 500);
    expect(RegExp(r'^[a-z2-9]{10}$').hasMatch(newInviteCode()), isTrue);
  });

  group('monthly expenses', () {
    Expense rent({String id = 'r1', DateTime? date, String? of}) => Expense(
          id: id,
          title: 'Rent',
          amountPaise: 3000000,
          date: (date ?? DateTime(2026, 1, 31)).millisecondsSinceEpoch,
          paidBy: const {'a': 3000000},
          owedBy: const {'a': 1500000, 'b': 1500000},
          splitMode: SplitMode.equal,
          createdBy: 'u1',
          createdAt: 0,
          repeatMonthly: true,
          recurringOf: of,
        );

    test('copies into this month, clamped to its last day', () {
      final due = dueRecurringCopies([rent()], DateTime(2026, 2, 10));
      expect(due, hasLength(1));
      expect(due.single.copy.id, 'r1_202602');
      expect(DateTime.fromMillisecondsSinceEpoch(due.single.copy.date),
          DateTime(2026, 2, 28));
      expect(due.single.copy.recurringOf, 'r1');
    });

    test('nothing when this month already has its copy', () {
      final copy = rent(id: 'r1_202602', date: DateTime(2026, 2, 28), of: 'r1');
      expect(dueRecurringCopies([rent(), copy], DateTime(2026, 2, 10)),
          isEmpty);
    });

    test('nothing in the month the expense was added', () {
      expect(dueRecurringCopies([rent()], DateTime(2026, 1, 31)), isEmpty);
    });
  });
}
