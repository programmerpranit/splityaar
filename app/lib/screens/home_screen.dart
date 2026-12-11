import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/auth.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'create_group_screen.dart';
import 'group_screen.dart';
import 'join_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _askedName = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = ref.read(authStateProvider).value;
    if (!_askedName && (user?.displayName ?? '').trim().isEmpty) {
      _askedName = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _askName());
    }
  }

  Future<void> _askName() async {
    final s = S.of(context);
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Brand.paper,
        title: Text(s.t('yourName')),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: Text(s.t('save'))),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await AuthService.instance.setName(name);
    } else if (mounted) {
      _askName();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = ref.watch(authStateProvider).value;
    if (user == null) return const SizedBox.shrink();
    final groups = ref.watch(myGroupsProvider(user.uid));
    final name = (user.displayName ?? '').trim();

    return Scaffold(
      body: SafeArea(
        child: groups.when(
          loading: () => const Center(
              child: CircularProgressIndicator(color: Brand.ink)),
          error: (e, _) => Center(child: Text(s.t('error'))),
          data: (list) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name.isEmpty ? 'SplitYaar' : s.f('hi', {'name': name}),
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.9),
                        ),
                      ),
                      IconButton(
                        tooltip: s.t('profile'),
                        icon: const Icon(Icons.person_outline),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ProfileScreen())),
                      ),
                    ],
                  ),
                ),
              ),
              if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverToBoxAdapter(
                      child: _OverallCard(groups: list, uid: user.uid)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  sliver: SliverToBoxAdapter(
                      child: SectionTitle(s.t('yourGroups'))),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) =>
                        _GroupTile(group: list[i], uid: user.uid),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.link),
                label: Text(s.t('joinWithLink')),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const JoinScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PressButton(
                label: s.t('newGroup'),
                icon: Icons.add,
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CreateGroupScreen())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const RubberSeal(
              ring: 'SPLITYAAR · NO LIMITS · ', center: '₹0', color: Brand.green),
          const SizedBox(height: 20),
          Text(s.t('noGroupsTitle'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(s.t('noGroupsBody'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted, fontSize: 15)),
        ],
      ),
    );
  }
}

class _OverallCard extends ConsumerWidget {
  const _OverallCard({required this.groups, required this.uid});
  final List<Group> groups;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    var total = 0;
    for (final g in groups) {
      final v = ref.watch(groupViewProvider((groupId: g.id, uid: uid))).value;
      total += v?.myNet ?? 0;
    }
    final label = total > 0
        ? s.t('overallGetBack')
        : total < 0
            ? s.t('overallOwe')
            : s.t('allSettled');
    return InkCard(
      color: Brand.yellow,
      shadow: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            const Positioned.fill(
                child: Guilloche(color: Brand.ink, opacity: 0.12)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label.toUpperCase(), style: monoLabel(color: Brand.ink)),
                  const SizedBox(height: 8),
                  Text(formatPaise(total.abs()), style: bigNumber(size: 46)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends ConsumerWidget {
  const _GroupTile({required this.group, required this.uid});
  final Group group;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final view = ref.watch(groupViewProvider((groupId: group.id, uid: uid)));
    final note = NoteColor.of(group.colorKey);
    final v = view.value;
    final net = v?.myNet ?? 0;
    final active = v?.members.where((m) => !m.left).length ?? 0;
    final waiting = v?.waitingOnMe.length ?? 0;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => GroupScreen(groupId: group.id))),
        child: InkCard(
          color: note.tint,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 44,
                decoration: BoxDecoration(
                  color: note.accent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Brand.ink, width: 2),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      waiting > 0
                          ? s.t('checkPayment')
                          : s.f('members', {'n': active}),
                      style: TextStyle(
                          fontSize: 13,
                          color: waiting > 0 ? Brand.ink : Brand.muted,
                          fontWeight:
                              waiting > 0 ? FontWeight.w800 : FontWeight.w400),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    net > 0
                        ? s.t('youGetBack')
                        : net < 0
                            ? s.t('youOwe')
                            : s.t('settled'),
                    style: const TextStyle(fontSize: 12, color: Brand.muted),
                  ),
                  if (net != 0)
                    Text(formatPaise(net.abs()),
                        style: bigNumber(
                            size: 18,
                            color: net > 0 ? Brand.green : Brand.red)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
