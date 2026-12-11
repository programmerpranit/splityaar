import 'dart:math';

import '../data/models.dart';

/// One monthly expense to copy into this month.
class RecurringCopy {
  const RecurringCopy(this.template, this.copy);

  /// The older copy, which stops repeating.
  final Expense template;

  /// This month's copy, which carries the repeat on.
  final Expense copy;
}

/// The copies of monthly expenses that this month doesn't have yet.
///
/// Copies get a fixed id per month (`<firstId>_YYYYMM`), so two phones
/// working this out at the same time write the same record, not two.
List<RecurringCopy> dueRecurringCopies(List<Expense> all, DateTime now) {
  final monthKey = '${now.year}${now.month.toString().padLeft(2, '0')}';
  final ids = all.map((e) => e.id).toSet();
  final out = <RecurringCopy>[];
  for (final t in all.where((e) => e.repeatMonthly && !e.deleted)) {
    final start = DateTime.fromMillisecondsSinceEpoch(t.date);
    if (start.year * 12 + start.month >= now.year * 12 + now.month) continue;
    final templateId = t.recurringOf ?? t.id;
    final copyId = '${templateId}_$monthKey';
    if (ids.contains(copyId)) continue;
    final day = min(start.day, DateTime(now.year, now.month + 1, 0).day);
    out.add(RecurringCopy(
      t,
      t.copyWith(
        id: copyId,
        date: DateTime(now.year, now.month, day).millisecondsSinceEpoch,
        recurringOf: templateId,
        repeatMonthly: true,
      ),
    ));
  }
  return out;
}
