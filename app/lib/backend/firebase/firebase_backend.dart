import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../data/auth.dart';
import '../../data/push.dart';
import '../../data/repository.dart';
import '../../firebase_options.dart';
import 'fcm_push_service.dart';
import 'firebase_auth_service.dart';
import 'firestore_repository.dart';

/// Starts Firebase and returns the app's [Repository]. Also sets
/// [AuthService.instance] and [PushService.instance].
///
/// This is the one place the app picks its backend. A custom backend gets
/// its own start function with the same shape; main.dart calls it instead.
Future<Repository> startFirebaseBackend() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Keep a full local copy so the app works with no signal and syncs later.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  final repo = FirestoreRepository(FirebaseFirestore.instance);
  AuthService.instance = FirebaseAuthService();
  PushService.instance = FcmPushService(repo);
  return repo;
}
