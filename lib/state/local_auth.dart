import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A friendly error to show the user ("That username is taken").
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

class Account {
  final String username; // as typed at sign up (shown in the app)
  final String email;
  final String salt;
  final String hash;
  final DateTime createdAt;

  const Account({
    required this.username,
    required this.email,
    required this.salt,
    required this.hash,
    required this.createdAt,
  });

  /// Stable id used for storage keys (usernames are case-insensitive).
  String get id => username.toLowerCase();

  Map<String, dynamic> toJson() => {
        'username': username,
        'email': email,
        'salt': salt,
        'hash': hash,
        'createdAt': createdAt.toIso8601String(),
      };

  static Account fromJson(Map<String, dynamic> j) => Account(
        username: j['username'] as String,
        email: j['email'] as String? ?? '',
        salt: j['salt'] as String,
        hash: j['hash'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  Account copyWith({String? salt, String? hash}) => Account(
        username: username,
        email: email,
        salt: salt ?? this.salt,
        hash: hash ?? this.hash,
        createdAt: createdAt,
      );
}

/// Accounts that live on this device only.
///
/// Passwords are never stored: each one is mixed with a random "salt" and
/// run through SHA-256 many times, and only that result is kept. To check a
/// password we repeat the same steps and compare.
///
/// To move to Firebase later, replace this class with one that has the same
/// methods (signUp / signIn / changePassword / resetPassword) and calls
/// FirebaseAuth instead. Nothing else in the app talks to accounts directly.
class LocalAuth {
  static const _key = 'anycook_accounts_v1';
  static const _rounds = 10000;
  static final _usernamePattern = RegExp(r'^[A-Za-z0-9_.]{3,20}$');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<Map<String, Account>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, Account.fromJson(Map<String, dynamic>.from(v as Map))));
    } catch (_) {
      return {};
    }
  }

  Future<void> _save(Map<String, Account> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(accounts.map((k, v) => MapEntry(k, v.toJson()))));
  }

  static String _newSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String _hash(String password, String salt) {
    final saltBytes = utf8.encode(salt);
    var digest = sha256.convert([...saltBytes, ...utf8.encode(password)]);
    for (var i = 1; i < _rounds; i++) {
      digest = sha256.convert([...digest.bytes, ...saltBytes]);
    }
    return base64Encode(digest.bytes);
  }

  /// Compares without stopping at the first difference.
  static bool _same(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static void _checkPassword(String password) {
    if (password.length < 6) throw const AuthException('Use at least 6 characters for your password.');
  }

  Future<Account?> find(String username) async => (await _load())[username.trim().toLowerCase()];

  Future<Account> signUp({required String username, required String email, required String password}) async {
    final name = username.trim();
    final mail = email.trim();
    if (!_usernamePattern.hasMatch(name)) {
      throw const AuthException('Usernames are 3–20 letters, numbers, dots or underscores.');
    }
    if (!_emailPattern.hasMatch(mail)) throw const AuthException("That email doesn't look right.");
    _checkPassword(password);

    final accounts = await _load();
    if (accounts.containsKey(name.toLowerCase())) throw const AuthException('That username is taken. Try another.');
    if (accounts.values.any((a) => a.email.toLowerCase() == mail.toLowerCase())) {
      throw const AuthException('An account already uses that email. Try signing in.');
    }
    final salt = _newSalt();
    final account = Account(
      username: name,
      email: mail,
      salt: salt,
      hash: _hash(password, salt),
      createdAt: DateTime.now(),
    );
    accounts[account.id] = account;
    await _save(accounts);
    return account;
  }

  /// [identifier] can be the username or the email.
  Future<Account> signIn({required String identifier, required String password}) async {
    final id = identifier.trim().toLowerCase();
    if (id.isEmpty || password.isEmpty) throw const AuthException('Enter your username and password.');
    final accounts = await _load();
    final account = accounts[id] ?? accounts.values.where((a) => a.email.toLowerCase() == id).firstOrNull;
    // Same message either way, so nobody can find out which usernames exist.
    if (account == null || !_same(_hash(password, account.salt), account.hash)) {
      throw const AuthException("That username and password don't match.");
    }
    return account;
  }

  Future<void> changePassword({
    required String username,
    required String oldPassword,
    required String newPassword,
  }) async {
    final accounts = await _load();
    final account = accounts[username.toLowerCase()];
    if (account == null) throw const AuthException('Sign in again and try once more.');
    if (!_same(_hash(oldPassword, account.salt), account.hash)) {
      throw const AuthException('Your current password is incorrect.');
    }
    _checkPassword(newPassword);
    final salt = _newSalt();
    accounts[account.id] = account.copyWith(salt: salt, hash: _hash(newPassword, salt));
    await _save(accounts);
  }

  /// Device-only reset: proves ownership with username + the sign-up email.
  // Backend needed: a real reset emails a one-time link instead.
  Future<void> resetPassword({
    required String username,
    required String email,
    required String newPassword,
  }) async {
    final accounts = await _load();
    final account = accounts[username.trim().toLowerCase()];
    if (account == null || account.email.toLowerCase() != email.trim().toLowerCase()) {
      throw const AuthException("That username and email don't match an account on this device.");
    }
    _checkPassword(newPassword);
    final salt = _newSalt();
    accounts[account.id] = account.copyWith(salt: salt, hash: _hash(newPassword, salt));
    await _save(accounts);
  }
}
