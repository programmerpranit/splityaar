// Seeds demo groups for store screenshots, then starts the normal app.
//
// Run on a simulator or emulator with a fresh install (it signs in as a new
// guest, so nothing touches a real account):
//   flutter run -t tool/store_screenshots.dart -d <device>
// Then capture with `xcrun simctl io <device> screenshot <file>.png` (iOS) or
// `adb exec-out screencap -p` (Android). See docs/store/listing.md.
//
// The data matches the Android screenshots in assets/screenshots/android-en/.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splityaar/backend/firebase/firebase_backend.dart';
import 'package:splityaar/core/money.dart';
import 'package:splityaar/data/auth.dart';
import 'package:splityaar/data/models.dart';
import 'package:splityaar/data/providers.dart';
import 'package:splityaar/data/repository.dart';
import 'package:splityaar/main.dart';

const me = 'Riya';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await startFirebaseBackend();
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthService.instance;
  if (auth.currentUser == null) await auth.signInAsGuest();
  await auth.setName(me);
  final uid = auth.currentUser!.uid;

  final existing = await repo.watchMyGroups(uid).first;
  if (existing.isEmpty) {
    await _group(repo, uid, 'Goa trip', GroupType.trip, 'peach', [
      ('Scooter rental', 2400, me, false),
      ('Dinner at the shack', 3600, 'Meera', false),
      ('Villa in Anjuna', 18000, 'Kabir', false),
    ]);
    await _group(repo, uid, 'Flat 302', GroupType.flat, 'teal', [
      ('Electricity', 3200, 'Aarav', false),
      ('Rent', 24000, me, true),
      ('WiFi', 999, 'Kabir', false),
      ('Groceries', 2450, 'Meera', false),
    ]);
  }

  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      repoProvider.overrideWithValue(repo),
    ],
    child: const SplitYaarApp(),
  ));
}

Future<void> _group(Repository repo, String uid, String name, GroupType type,
    String color, List<(String, int, String, bool)> expenses) async {
  final gid = repo.createGroup(
    uid: uid,
    myName: me,
    name: name,
    type: type,
    colorKey: color,
    ghostNames: const ['Aarav', 'Kabir', 'Meera'],
  );
  final members =
      await repo.watchMembers(gid).firstWhere((m) => m.length == 4);
  String idOf(String n) => members.firstWhere((m) => m.name == n).id;
  final ids = members.map((m) => m.id).toList();
  final today = DateTime.now();
  final date = DateTime(today.year, today.month, today.day, 12);
  for (final (i, (title, rupees, payer, repeat)) in expenses.indexed) {
    final paise = rupees * 100;
    repo.addExpense(
      gid,
      Expense(
        id: '',
        title: title,
        amountPaise: paise,
        date: date.millisecondsSinceEpoch,
        paidBy: {idOf(payer): paise},
        owedBy: splitEqually(paise, ids),
        splitMode: SplitMode.equal,
        createdBy: uid,
        createdAt: DateTime.now().millisecondsSinceEpoch + i,
        repeatMonthly: repeat,
      ),
      uid,
      me,
    );
  }
}
