import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../data/push.dart';
import '../../data/repository.dart';

/// [PushService] on Firebase Cloud Messaging.
///
/// Uses FCM registration tokens. firebase_messaging 17 deprecates them in
/// favour of installation IDs, but the Admin SDK on the server (13.x) only
/// sends to tokens, so tokens it is until the server side catches up.
class FcmPushService extends PushService {
  FcmPushService(this._repo);
  final Repository _repo;

  StreamSubscription<String>? _refresh;
  String? _token;

  static PushMessage _toApp(RemoteMessage m) => PushMessage(
        groupId: m.data['groupId'] as String?,
        body: m.notification?.body,
      );

  @override
  Future<void> register(String uid, String lang, {bool ask = false}) async {
    try {
      final fm = FirebaseMessaging.instance;
      var settings = await fm.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.notDetermined &&
          ask) {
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
      _repo.saveDevice(uid, token,
          lang: lang, platform: Platform.isIOS ? 'ios' : 'android');

  @override
  Future<void> unregister(String uid) async {
    try {
      await _refresh?.cancel();
      _refresh = null;
      // ignore: deprecated_member_use
      final token = _token ?? await FirebaseMessaging.instance.getToken();
      if (token != null) await _repo.removeDevice(uid, token);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      _token = null;
    } catch (e) {
      debugPrint('SplitYaar push removal failed: $e');
    }
  }

  @override
  Future<void> forgetAllDevices(String uid) async {
    await _repo.removeAllDevices(uid);
    await unregister(uid);
  }

  @override
  Future<PushMessage?> initialMessage() async {
    final m = await FirebaseMessaging.instance.getInitialMessage();
    return m == null ? null : _toApp(m);
  }

  @override
  Stream<PushMessage> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_toApp);

  @override
  Stream<PushMessage> get foreground => FirebaseMessaging.onMessage.map(_toApp);
}
