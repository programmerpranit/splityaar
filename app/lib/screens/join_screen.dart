import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'group_screen.dart';

/// Join by invite link or code, then pick which member you are.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key, this.initialCode});
  final String? initialCode;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final _code = TextEditingController();
  final _upi = TextEditingController();
  bool _busy = false;
  String? _error;
  Invite? _invite;
  bool _joined = false;

  @override
  void initState() {
    super.initState();
    _upi.text = ref.read(defaultUpiProvider);
    if (widget.initialCode != null) {
      _code.text = widget.initialCode!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _find());
    }
  }

  Future<void> _find() async {
    final s = S.of(context);
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(repoProvider);
      final invite = await repo
          .lookupInvite(inviteCodeFrom(_code.text))
          .timeout(const Duration(seconds: 15));
      if (invite == null) {
        setState(() => _error = s.t('inviteNotFound'));
        return;
      }
      await repo.joinGroup(invite, user.uid).timeout(const Duration(seconds: 15));
      setState(() {
        _invite = invite;
        _joined = true;
      });
    } catch (e) {
      debugPrint('Join failed: $e');
      setState(() => _error = s.t('needsInternet'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validUpi() {
    final upi = _upi.text.trim();
    if (upi.isEmpty) return null;
    if (!looksLikeUpiId(upi)) {
      showInfo(context, S.of(context).t('invalidUpi'));
      return '';
    }
    ref.read(defaultUpiProvider.notifier).set(upi);
    return upi;
  }

  void _claim(Member m) {
    final user = ref.read(authStateProvider).value!;
    final upi = _validUpi();
    if (upi == '') return;
    ref.read(repoProvider).claimMember(_invite!.groupId, m, user.uid, upi);
    _open();
  }

  Future<void> _addMe() async {
    final s = S.of(context);
    final user = ref.read(authStateProvider).value!;
    final upi = _validUpi();
    if (upi == '') return;
    var name = (user.displayName ?? '').trim();
    if (name.isEmpty) name = s.t('you');
    ref.read(repoProvider).addSelfAsMember(_invite!.groupId, user.uid, name, upi);
    _open();
  }

  void _open() => Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => GroupScreen(groupId: _invite!.groupId)));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('joinTitle'))),
      body: _joined ? _pickMember(context) : _enterCode(context),
    );
  }

  Widget _enterCode(BuildContext context) {
    final s = S.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _code,
          autofocus: widget.initialCode == null,
          autocorrect: false,
          decoration: InputDecoration(
              labelText: s.t('joinHint'), errorText: _error),
          onSubmitted: (_) => _find(),
        ),
        const SizedBox(height: 20),
        if (_busy)
          const Center(child: CircularProgressIndicator(color: Brand.ink))
        else
          PressButton(label: s.t('findGroup'), onPressed: _find),
      ],
    );
  }

  Widget _pickMember(BuildContext context) {
    final s = S.of(context);
    final user = ref.watch(authStateProvider).value!;
    final members = ref.watch(membersProvider(_invite!.groupId));
    return members.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: Brand.ink)),
      error: (_, _) => Center(child: Text(s.t('error'))),
      data: (list) {
        // Already in this group from another visit: go straight in.
        if (list.any((m) => m.uid == user.uid)) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _open());
          return const SizedBox.shrink();
        }
        final open = list.where((m) => m.uid == null && !m.left).toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(s.f('invitedYou', {'who': _invite!.invitedBy}),
                style: const TextStyle(color: Brand.muted)),
            Text(_invite!.groupName,
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1)),
            const SizedBox(height: 16),
            TextField(
              controller: _upi,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                  labelText: s.t('yourUpi'), helperText: s.t('upiHelp')),
            ),
            if (open.isNotEmpty) ...[
              SectionTitle(s.t('whichIsYou')),
              InkCard(
                child: Column(
                  children: [
                    for (var i = 0; i < open.length; i++) ...[
                      if (i > 0) const DashLine(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        minTileHeight: 60,
                        leading: Avatar(open[i].initial,
                            color: memberColors[i % memberColors.length]),
                        title: Text(open[i].name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _claim(open[i]),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                  onPressed: _addMe, child: Text(s.t('imNew'))),
            ] else ...[
              const SizedBox(height: 24),
              PressButton(label: s.t('join'), onPressed: _addMe),
            ],
          ],
        );
      },
    );
  }
}
