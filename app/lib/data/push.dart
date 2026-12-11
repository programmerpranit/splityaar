import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Where the push function lives: web/api/notify.js on Vercel.
const apiBaseUrl = 'https://splityaar.pranitpatil.com';

/// Push notifications for reminders and new expenses.
///
/// Uses FCM registration tokens. firebase_messaging 17 deprecates them in
/// favour of installation IDs, but the Admin SDK on the server (13.x) only
/// sends to tokens, so tokens it is until the server side catches up.
///
/// Each phone saves its FCM token at users/{uid}/devices/{token}. The app
/// asks the Vercel function to send a push; the function checks the sign-in,
/// the group and its own rate limits, and writes the text itself.
class PushService {
  PushService._();
  static final instance = PushService._();

  StreamSubscription<String>? _refresh;
  String? _token;

  CollectionReference<Map<String, dynamic>> _devices(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('devices');

  /// Saves this phone's token. With [ask], shows the system permission
  /// prompt if the person hasn't answered it yet.
  Future<void> register(String uid, String lang, {bool ask = false}) async {
    try {
      final fm = FirebaseMessaging.instance;
      var settings = await fm.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.notDetermined && ask) {
        settings = await fm.requestPermission();
      }
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      // ignore: deprecated_member_use
      final token = await fm.getToken();
      if (token == null) return;
      _token = token;
      await _save(uid, token, lang);
      await _refresh?.cancel();
      // ignore: deprecated_member_use
      _refresh = fm.onTokenRefresh.listen((t) {
        _token = t;
        _save(uid, t, lang);
      });
    } catch (e) {
      debugPrint('SplitYaar push setup failed: $e');
    }
  }

  Future<void> _save(String uid, String token, String lang) =>
      _devices(uid).doc(token).set({
        'lang': lang,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });

  /// Stops pushes to this phone. Call while still signed in.
  Future<void> unregister(String uid) async {
    try {
      await _refresh?.cancel();
      _refresh = null;
      // ignore: deprecated_member_use
      final token = _token ?? await FirebaseMessaging.instance.getToken();
      if (token != null) await _devices(uid).doc(token).delete();
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      _token = null;
    } catch (e) {
      debugPrint('SplitYaar push removal failed: $e');
    }
  }

  /// Deletes every phone of this account, for "Delete my account".
  Future<void> forgetAllDevices(String uid) async {
    final all = await _devices(uid).get();
    for (final d in all.docs) {
      await d.reference.delete();
    }
    await unregister(uid);
  }

  Future<void> remind(String groupId, String toMember) =>
      _call({'groupId': groupId, 'type': 'reminder', 'toMember': toMember});

  Future<void> expenseAdded(String groupId, String expenseId) =>
      _call({'groupId': groupId, 'type': 'expense', 'expenseId': expenseId});

  /// Best effort: offline, or push not set up, just means no push. The
  /// in-app nudge and activity entry are already written.
  Future<void> _call(Map<String, String> body) async {
    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null) return;
      final res = await http
          .post(Uri.parse('$apiBaseUrl/api/notify'),
              headers: {
                'Authorization': 'Bearer $idToken',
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
