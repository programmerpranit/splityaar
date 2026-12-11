import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Sign-in with Google, Apple, or as a guest (Firebase anonymous auth).
///
/// A guest who later signs in with Google or Apple is linked, not replaced,
/// so their groups come with them.
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  bool _googleReady = false;

  User? get user => _auth.currentUser;

  Future<void> signInAsGuest() => _auth.signInAnonymously();

  Future<void> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      // On Android the server client id comes from google-services.json;
      // on iOS from GoogleService-Info.plist. See README.
      await google.initialize();
      _googleReady = true;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    await _signInOrLink(credential: credential);
  }

  Future<void> signInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        await current.linkWithProvider(provider);
        return;
      } on FirebaseAuthException catch (e) {
        if (e.code != 'credential-already-in-use') rethrow;
      }
    }
    await _auth.signInWithProvider(provider);
  }

  Future<void> _signInOrLink({required AuthCredential credential}) async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        await current.linkWithCredential(credential);
        return;
      } on FirebaseAuthException catch (e) {
        // That Google account already has SplitYaar data: use it.
        if (e.code != 'credential-already-in-use') rethrow;
      }
    }
    await _auth.signInWithCredential(credential);
  }

  Future<void> setName(String name) async =>
      _auth.currentUser?.updateDisplayName(name.trim());

  Future<void> signOut() async {
    if (_googleReady) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}
