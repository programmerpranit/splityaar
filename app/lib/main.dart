import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalCupertinoLocalizations, GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'data/providers.dart';
import 'data/push.dart';
import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'screens/group_screen.dart';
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
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class SplitYaarApp extends ConsumerStatefulWidget {
  const SplitYaarApp({super.key});

  @override
  ConsumerState<SplitYaarApp> createState() => _SplitYaarAppState();
}

class _SplitYaarAppState extends ConsumerState<SplitYaarApp> {
  final _links = AppLinks();
  StreamSubscription<Uri>? _sub;
  final _pushSubs = <StreamSubscription<RemoteMessage>>[];
  String? _pendingCode;

  @override
  void initState() {
    super.initState();
    _links.getInitialLink().then(_handleLink);
    _sub = _links.uriLinkStream.listen(_handleLink);

    // Tapping a notification opens its group.
    FirebaseMessaging.instance.getInitialMessage().then(_openPush);
    _pushSubs.add(FirebaseMessaging.onMessageOpenedApp.listen(_openPush));
    // With the app open, the system doesn't show it, so we do.
    _pushSubs.add(FirebaseMessaging.onMessage.listen((m) {
      final text = m.notification?.body;
      if (text == null) return;
      messengerKey.currentState?.showSnackBar(SnackBar(
        content: Text(text),
        action: m.data['groupId'] == null
            ? null
            : SnackBarAction(label: '→', onPressed: () => _openPush(m)),
      ));
    }));
    final user = ref.read(authStateProvider).value;
    if (user != null) _registerPush(user.uid);
  }

  void _registerPush(String uid) => PushService.instance
      .register(uid, ref.read(localeProvider).languageCode);

  void _openPush(RemoteMessage? m) {
    final gid = m?.data['groupId'];
    if (gid is! String || gid.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authStateProvider).value == null) return;
      navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => GroupScreen(groupId: gid)));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final s in _pushSubs) {
      s.cancel();
    }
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
    ref.listen(localeProvider, (prev, next) {
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid != null && prev != next) _registerPush(uid);
    });
    ref.listen(authStateProvider, (prev, next) {
      final uid = next.value?.uid;
      // Keeps this phone's token (and language) saved; asks nothing.
      if (uid != null && uid != prev?.value?.uid) _registerPush(uid);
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
      scaffoldMessengerKey: messengerKey,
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
