import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/auth.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) showInfo(context, S.of(context).t('signInFailed'));
      debugPrint('Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: Opacity(
                opacity: 0.35, child: Guilloche(color: Brand.yellow)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('No. SY-0001', style: monoLabel()),
                  const SizedBox(height: 8),
                  Text('SplitYaar', style: bigNumber(size: 56)),
                  const SizedBox(height: 16),
                  Text(s.t('tagline'),
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2)),
                  const SizedBox(height: 12),
                  Text(s.t('noLimits'),
                      style:
                          const TextStyle(fontSize: 15, color: Brand.muted)),
                  const Spacer(),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                          child: CircularProgressIndicator(color: Brand.ink)),
                    )
                  else ...[
                    PressButton(
                      label: s.t('signInGoogle'),
                      icon: Icons.account_circle_outlined,
                      onPressed: () =>
                          _run(AuthService.instance.signInWithGoogle),
                    ),
                    if (Platform.isIOS) ...[
                      const SizedBox(height: 12),
                      PressButton(
                        label: s.t('signInApple'),
                        icon: Icons.apple,
                        color: Brand.card,
                        onPressed: () =>
                            _run(AuthService.instance.signInWithApple),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _run(AuthService.instance.signInAsGuest),
                      child: Text(s.t('guest')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
