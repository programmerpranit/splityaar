import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth.dart';

/// Where the SplitYaar API lives: web/api on Vercel.
const apiBaseUrl = 'https://splityaar.pranitpatil.com';

/// A notification, as plain Dart.
class PushMessage {
  const PushMessage({this.groupId, this.body});
  final String? groupId;
  final String? body;
}

/// Push notifications for reminders and new expenses.
///
/// Today: Firebase Cloud Messaging for delivery
/// (lib/backend/firebase/fcm_push_service.dart), with device tokens saved
/// through [Repository] and the sending done by the SplitYaar API, so FCM
/// can stay even if the database moves.
abstract class PushService {
  /// Set once at start-up by the backend (lib/backend/).
  static late PushService instance;

  /// Saves this phone for pushes. With [ask], shows the system permission
  /// prompt if the person hasn't answered it yet.
  Future<void> register(String uid, String lang, {bool ask = false});

  /// Stops pushes to this phone. Call while still signed in.
  Future<void> unregister(String uid);

  /// Removes every phone of this account, for "Delete my account".
  Future<void> forgetAllDevices(String uid);

  /// The notification the app was opened from, if any.
  Future<PushMessage?> initialMessage();

  /// Notifications tapped while the app was in the background.
  Stream<PushMessage> get opened;

  /// Notifications that arrived while the app was open.
  Stream<PushMessage> get foreground;

  Future<void> remind(String groupId, String toMember) =>
      NotifyApi.post({'groupId': groupId, 'type': 'reminder', 'toMember': toMember});

  Future<void> expenseAdded(String groupId, String expenseId) =>
      NotifyApi.post({'groupId': groupId, 'type': 'expense', 'expenseId': expenseId});
}

/// Calls POST /api/notify. It doesn't depend on any backend SDK: it sends
/// the signed-in user's token from [AuthService.idToken].
class NotifyApi {
  /// Best effort: offline, or push not set up, just means no push. The
  /// in-app nudge and activity entry are already written.
  static Future<void> post(Map<String, String> body) async {
    try {
      final token = await AuthService.instance.idToken();
      if (token == null) return;
      final res = await http
          .post(Uri.parse('$apiBaseUrl/api/notify'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        debugPrint('SplitYaar push not sent (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      debugPrint('SplitYaar push not sent: $e');
    }
  }
}
