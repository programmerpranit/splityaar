import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/auth.dart';

/// [AuthService] on Firebase Auth: Google, Apple, or guest (anonymous).
///
/// A guest who later signs in with Google or Apple is linked, not replaced,
/// so their groups come with them.
class FirebaseAuthService implements AuthService {

  final _auth = FirebaseAuth.instance;
  bool _googleReady = false;
  String? _appleCode;

  static AppUser? _toApp(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          displayName: u.displayName,
          email: u.email,
          isGuest: u.isAnonymous,
        );

  @override
  AppUser? get currentUser => _toApp(_auth.currentUser);

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toApp);

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<void> signInAsGuest() => _auth.signInAnonymously();

  @override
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

  @override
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

  @override
  Future<void> setName(String name) async =>
      _auth.currentUser?.updateDisplayName(name.trim());

  /// Deleting an account needs a fresh sign-in. A guest has nothing to
  /// sign in again with, so they skip this.
  @override
  Future<void> reauthenticate() async {
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous) return;
    final providers = u.providerData.map((p) => p.providerId).toSet();
    if (providers.contains('google.com')) {
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        await google.initialize();
        _googleReady = true;
      }
      final account = await google.authenticate();
      await u.reauthenticateWithCredential(GoogleAuthProvider.credential(
          idToken: account.authentication.idToken));
    } else if (providers.contains('apple.com')) {
      final cred = await u.reauthenticateWithProvider(AppleAuthProvider());
      // Kept for revoking the Apple sign-in in deleteAccount.
      _appleCode = cred.additionalUserInfo?.authorizationCode;
    }
  }

  /// Deletes the Firebase account. Call after the group data is cleared.
  @override
  Future<void> deleteAccount() async {
    // Apple asks apps to revoke Sign in with Apple when an account is
    // deleted. Firebase does it with the Apple key set in the Firebase
    // console (see README), so no server of our own is needed.
    final code = _appleCode;
    _appleCode = null;
    if (code != null) {
      try {
        await _auth.revokeTokenWithAuthorizationCode(code);
      } catch (e) {
        debugPrint('Apple token revoke failed: $e');
      }
    }
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code, e.message);
    }
    if (_googleReady) await GoogleSignIn.instance.signOut();
  }

  @override
  Future<void> signOut() async {
    if (_googleReady) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}
