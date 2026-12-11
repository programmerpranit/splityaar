/// Who is signed in, as plain Dart. No backend types leak past this file.
class AppUser {
  const AppUser({
    required this.uid,
    this.displayName,
    this.email,
    this.isGuest = false,
  });

  final String uid;
  final String? displayName;
  final String? email;

  /// Signed in without an account (anonymous). Their data is lost if they
  /// sign out before linking Google or Apple.
  final bool isGuest;
}

/// A sign-in step that failed. [code] is one of the codes below, or the
/// backend's own code for anything else.
class AuthFailure implements Exception {
  const AuthFailure(this.code, [this.message]);
  final String code;
  final String? message;

  /// Deleting an account needs a fresh sign-in.
  static const requiresRecentLogin = 'requires-recent-login';

  @override
  String toString() => 'AuthFailure($code${message == null ? '' : ': $message'})';
}

/// Sign-in with Google, Apple, or as a guest.
///
/// Today: Firebase Auth (lib/backend/firebase/firebase_auth_service.dart).
/// A custom backend implements this and issues its own tokens; see
/// MIGRATION.md.
abstract interface class AuthService {
  /// Set once at start-up by the backend (lib/backend/).
  static late AuthService instance;

  AppUser? get currentUser;
  Stream<AppUser?> userChanges();

  Future<void> signInAsGuest();

  /// A guest who signs in with Google or Apple is linked, not replaced, so
  /// their groups come with them.
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();

  Future<void> setName(String name);

  /// A token the SplitYaar API (web/api) can check, or null if signed out.
  Future<String?> idToken();

  /// A fresh sign-in, needed before deleting the account.
  Future<void> reauthenticate();

  /// Deletes the account (and revokes Apple sign-in where used). Throws
  /// [AuthFailure] with [AuthFailure.requiresRecentLogin] if too long has
  /// passed since [reauthenticate].
  Future<void> deleteAccount();

  Future<void> signOut();
}
