import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../data/auth.dart';
import '../data/providers.dart';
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
    _name.text = FirebaseAuth.instance.currentUser?.displayName ?? '';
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
    await AuthService.instance.signOut();
    nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = ref.watch(authStateProvider).value;
    final locale = ref.watch(localeProvider);
    final guest = user?.isAnonymous ?? false;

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
          const SizedBox(height: 16),
          PressButton(
            label: s.t('signOut'),
            color: Brand.card,
            icon: Icons.logout,
            onPressed: () => _signOut(guest),
          ),
        ],
      ),
    );
  }
}
