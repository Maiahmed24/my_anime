import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AuthResult {
  final bool ok;
  final String message;
  const AuthResult(this.ok, this.message);
}

/// WARNING: saving passwords in shared_preferences is NOT safe.
/// Practice only. Real auth (JWT + secure storage) comes later in the course.
class AuthService {
  AuthService(this._prefs);
  final SharedPreferences _prefs;

  static const _usersKey = 'users';
  static const _currentKey = 'currentUser';

  String? get currentUser => _prefs.getString(_currentKey);

  Map<String, String> _readUsers() {
    final raw = _prefs.getString(_usersKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map;
      return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }

  Future<AuthResult> signUp(String username, String password) async {
    final users = _readUsers();
    if (users.containsKey(username)) {
      return const AuthResult(false, 'Username already exists');
    }
    users[username] = password;
    await _prefs.setString(_usersKey, jsonEncode(users));
    return const AuthResult(true, 'Account created');
  }

  Future<AuthResult> login(String username, String password) async {
    final users = _readUsers();
    if (!users.containsKey(username) || users[username] != password) {
      return const AuthResult(false, 'Wrong username or password');
    }
    await _prefs.setString(_currentKey, username);
    return const AuthResult(true, 'Logged in');
  }

  Future<void> logout() async {
    await _prefs.remove(_currentKey);
  }
}