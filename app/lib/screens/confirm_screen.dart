import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';

/// Shown to the person who should have got the money. Only their
/// "yes" moves the balance.
class ConfirmScreen extends ConsumerWidget {
  const ConfirmScreen(
      {super.key, required this.groupId, required this.settlementId});
  final String groupId;
  final String settlementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final v = ref.watch(groupViewProvider((groupId: groupId, uid: uid))).value;
    Settlement? st;
    for (final x in v?.settlements ?? const <Settlement>[]) {
      if (x.id == settlementId) st = x;
    }
    if (v == null || st == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink)));
    }
    final p = st;
    final amt = formatPaise(p.amountPaise);
    final when = DateFormat.MMMd(Localizations.localeOf(context).languageCode)
        .add_jm()
        .format(DateTime.fromMillisecondsSinceEpoch(p.createdAt));
    final repo = ref.read(repoProvider);
    final myName = v.me?.name ?? '';
    final resolved = p.status != SettlementStatus.claimed;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('confirmPayment'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          InkCard(
            shadow: true,
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  const Positioned.fill(child: Guilloche(color: Brand.green)),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            s.f('paymentFrom', {
                              'from': v.nameOf(p.fromMember),
                              'to': v.nameOf(p.toMember, you: s.t('you')),
                            }).toUpperCase(),
                            style: monoLabel(color: Brand.ink)),
                        const SizedBox(height: 4),
                        Text(amt, style: bigNumber()),
                        Text(
                            '${p.method == SettlementMethod.cash ? s.t('byCash') : s.t('byUpi')} · $when',
                            style: const TextStyle(color: Brand.muted)),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 8,
                    child: StampIn(
                      show: p.status == SettlementStatus.confirmed,
                      child: RubberSeal(
                        ring: 'SPLITYAAR · ${s.t('settledStamp')} · ',
                        center: '✓',
                        color: Brand.green,
                        size: 96,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (p.status == SettlementStatus.confirmed)
            Text(s.t('confirmedText'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
          else if (p.status == SettlementStatus.disputed)
            Text(s.t('disputedText'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
          else if (p.status == SettlementStatus.cancelled)
            Text(s.t('error'))
          else ...[
            PressButton(
              label: s.f('gotIt', {'amt': amt}),
              icon: Icons.check,
              color: Brand.yellow,
              onPressed: () {
                HapticFeedback.mediumImpact();
                repo.resolvePayment(
                    groupId, p, SettlementStatus.confirmed, uid, myName);
              },
            ),
            const SizedBox(height: 12),
            PressButton(
              label: s.t('didntGet'),
              color: Brand.card,
              onPressed: () => repo.resolvePayment(
                  groupId, p, SettlementStatus.disputed, uid, myName),
            ),
          ],
          if (resolved) ...[
            const SizedBox(height: 24),
            PressButton(
                label: s.t('done'), onPressed: () => Navigator.pop(context)),
          ],
        ],
      ),
    );
  }
}
