import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalCupertinoLocalizations, GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'data/providers.dart';
import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'screens/join_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Keep a full local copy so the app works with no signal and syncs later.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const SplitYaarApp(),
  ));
}

final navigatorKey = GlobalKey<NavigatorState>();

class SplitYaarApp extends ConsumerStatefulWidget {
  const SplitYaarApp({super.key});

  @override
  ConsumerState<SplitYaarApp> createState() => _SplitYaarAppState();
}

class _SplitYaarAppState extends ConsumerState<SplitYaarApp> {
  final _links = AppLinks();
  StreamSubscription<Uri>? _sub;
  String? _pendingCode;

  @override
  void initState() {
    super.initState();
    _links.getInitialLink().then(_handleLink);
    _sub = _links.uriLinkStream.listen(_handleLink);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Opens the join screen for https://splityaar.pranitpatil.com/j/<code>.
  void _handleLink(Uri? uri) {
    if (uri == null) return;
    final segs = uri.pathSegments;
    if (segs.length < 2 || segs.first != 'j') return;
    final code = segs[1].toLowerCase();
    final signedIn = ref.read(authStateProvider).value != null;
    if (!signedIn) {
      setState(() => _pendingCode = code);
      return;
    }
    navigatorKey.currentState?.push(MaterialPageRoute(
        builder: (_) => JoinScreen(initialCode: code)));
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final auth = ref.watch(authStateProvider);

    // A link opened before sign-in waits until the person is signed in.
    ref.listen(authStateProvider, (prev, next) {
      if (next.value != null && _pendingCode != null) {
        final code = _pendingCode!;
        _pendingCode = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          navigatorKey.currentState?.push(MaterialPageRoute(
              builder: (_) => JoinScreen(initialCode: code)));
        });
      }
    });

    return MaterialApp(
      title: 'SplitYaar',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(locale),
      locale: locale,
      supportedLocales: S.supported,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: auth.when(
        data: (user) => user == null ? const SignInScreen() : const HomeScreen(),
        loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Brand.ink))),
        error: (e, _) => const SignInScreen(),
      ),
    );
  }
}
