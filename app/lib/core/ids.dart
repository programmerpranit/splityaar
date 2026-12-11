import 'dart:math';

final _rng = Random.secure();

/// A random UUID (version 4) for new groups, members, expenses and so on.
///
/// Ids are made on the phone, not by the database, so a record keeps the
/// same id offline, after sync, and after a move to another backend.
String newId() {
  final b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

const _codeAlphabet = 'abcdefghjkmnpqrstuvwxyz23456789';

/// A 10-character invite code, about 49 bits of randomness. Anyone with the
/// link can join, so it must not be guessable.
String newInviteCode() => List.generate(
    10, (_) => _codeAlphabet[_rng.nextInt(_codeAlphabet.length)]).join();
