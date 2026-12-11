// PLACEHOLDER. Replace this file by running, from the app folder:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=<your-firebase-project-id>
//
// That writes your project's real options here (and google-services.json /
// GoogleService-Info.plist). These values are not secret, but they are yours,
// so they are not committed to the public repo.

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'Firebase is not configured yet. Run `flutterfire configure` in the '
        'app folder (see README.md).',
      );
}
