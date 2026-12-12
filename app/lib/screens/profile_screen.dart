import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/auth.dart';
import '../data/providers.dart';
import '../data/push.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _upi = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = AuthService.instance.currentUser?.displayName ?? '';
    _upi.text = ref.read(defaultUpiProvider);
  }

  @override
  void dispose() {
    _name.dispose();
    _upi.dispose();
    super.dispose();
  }

  Future<void> _signOut(bool guest) async {
    final s = S.of(context);
    if (guest) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(s.t('guestSignOutWarn')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(s.t('cancel'))),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(s.t('signOut'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    final nav = Navigator.of(context);
    final uid = AuthService.instance.currentUser?.uid;
    if (uid != null) await PushService.instance.unregister(uid);
    await AuthService.instance.signOut();
    nav.popUntil((r) => r.isFirst);
  }

  Future<void> _download() async {
    final s = S.of(context);
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    try {
      final data = await ref.read(repoProvider).exportMyData(user);
      final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
      await SharePlus.instance.share(ShareParams(
        subject: s.t('dataExportSubject'),
        files: [XFile.fromData(bytes, mimeType: 'application/json')],
        fileNameOverrides: ['splityaar-my-data.json'],
      ));
    } catch (_) {
      if (mounted) showInfo(context, s.t('error'));
    }
  }

  Future<void> _delete() async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => const _DeleteDialog(),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final user = AuthService.instance.currentUser;
    if (user == null) return;

    // A fresh sign-in first, so we never clear the groups and then fail
    // to delete the account.
    try {
      await AuthService.instance.reauthenticate();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.t('reauthNeeded'))));
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
          child: CircularProgressIndicator(color: Brand.yellow)),
    );
    try {
      await PushService.instance.forgetAllDevices(user.uid);
      await ref.read(repoProvider).forgetMe(user.uid);
      await AuthService.instance.deleteAccount();
      final prefs = ref.read(prefsProvider);
      await prefs.remove('upiId');
      nav.popUntil((r) => r.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(s.t('accountDeleted'))));
    } on AuthFailure catch (e) {
      nav.pop();
      messenger.showSnackBar(SnackBar(
          content: Text(e.code == AuthFailure.requiresRecentLogin
              ? s.t('reauthNeeded')
              : s.t('error'))));
    } catch (_) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.t('error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = ref.watch(authStateProvider).value;
    final locale = ref.watch(localeProvider);
    final guest = user?.isGuest ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('profile'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: s.t('yourName'),
              suffixIcon: IconButton(
                icon: const Icon(Icons.check),
                onPressed: () async {
                  final n = _name.text.trim();
                  if (n.isEmpty) return;
                  FocusScope.of(context).unfocus();
                  await AuthService.instance.setName(n);
                  if (context.mounted) showInfo(context, s.t('done'));
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _upi,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.t('yourUpi'),
              hintText: 'name@okbank',
              helperText: s.t('upiHelp'),
              suffixIcon: IconButton(
                icon: const Icon(Icons.check),
                onPressed: () {
                  final u = _upi.text.trim();
                  if (u.isNotEmpty && !looksLikeUpiId(u)) {
                    showInfo(context, s.t('invalidUpi'));
                    return;
                  }
                  ref.read(defaultUpiProvider.notifier).set(u);
                  FocusScope.of(context).unfocus();
                  showInfo(context, s.t('done'));
                },
              ),
            ),
          ),
          SectionTitle(s.t('language')),
          Wrap(
            spacing: 8,
            children: [
              for (final l in S.supported)
                ChoiceChip(
                  label: Text(S.names[l.languageCode]!),
                  selected: locale.languageCode == l.languageCode,
                  onSelected: (_) =>
                      ref.read(localeProvider.notifier).set(l.languageCode),
                ),
            ],
          ),
          if (guest) ...[
            const SizedBox(height: 24),
            InkCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('guestNote')),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        await AuthService.instance.signInWithGoogle();
                      } catch (_) {
                        if (context.mounted) showInfo(context, s.t('signInFailed'));
                      }
                    },
                    child: Text(s.t('signInGoogle')),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          const DashLine(),
          const SizedBox(height: 16),
          Text(s.t('about'), style: const TextStyle(color: Brand.muted)),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(Icons.code, size: 18),
            label: Text(s.t('sourceCode')),
            onPressed: () => launchUrl(Uri.parse(sourceCodeUrl),
                mode: LaunchMode.externalApplication),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(Icons.privacy_tip_outlined, size: 18),
            label: Text(s.t('privacyPolicy')),
            onPressed: () => launchUrl(Uri.parse(privacyUrl),
                mode: LaunchMode.externalApplication),
          ),
          const SizedBox(height: 16),
          PressButton(
            label: s.t('signOut'),
            color: Brand.card,
            icon: Icons.logout,
            onPressed: () => _signOut(guest),
          ),
          SectionTitle(s.t('yourData')),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(Icons.download, size: 18),
            label: Text(s.t('downloadData')),
            onPressed: _download,
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
                padding: EdgeInsets.zero, foregroundColor: Brand.red),
            icon: const Icon(Icons.delete_forever, size: 18),
            label: Text(s.t('deleteAccount')),
            onPressed: _delete,
          ),
        ],
      ),
    );
  }
}

/// Says what deleting does, and which groups still have money to settle.
class _DeleteDialog extends ConsumerWidget {
  const _DeleteDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final groups = ref.watch(myGroupsProvider(uid)).value ?? const [];
    final owes = <String>[];
    for (final g in groups) {
      final v = ref.watch(groupViewProvider((groupId: g.id, uid: uid))).value;
      if (v != null && v.myNet != 0) {
        owes.add('${g.name} (${formatPaise(v.myNet, showPlus: true)})');
      }
    }
    return AlertDialog(
      title: Text(s.t('deleteTitle')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.f('deleteWarn', {'n': groups.length})),
          if (owes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(s.f('deleteOwes', {'groups': owes.join(', ')}),
                style: const TextStyle(
                    color: Brand.red, fontWeight: FontWeight.w700)),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel'))),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Brand.red),
          onPressed: () => Navigator.pop(context, true),
          child: Text(s.t('deleteConfirm')),
        ),
      ],
    );
  }
}
