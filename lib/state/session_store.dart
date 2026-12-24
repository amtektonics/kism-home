import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStore {
  SessionStore({
    FlutterSecureStorage? secureStorage,
  }) : _secure = secureStorage ?? const FlutterSecureStorage();

  static const _urlKey = 'petdb_url';
  static const _kioskKey = 'kiosk_mode';
  static const _pinKey = 'kiosk_pin';
  static const _groupFilterKey = 'display_group_id';
  static const _tokenKey = 'petdb_token';
  static const _usernameKey = 'petdb_username';
  static const _passwordKey = 'petdb_password';
  static const _expiresKey = 'petdb_expires';

  final FlutterSecureStorage _secure;

  Future<String?> readUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_urlKey);
  }

  Future<void> writeUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url);
  }

  Future<bool> readKioskMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kioskKey) ?? false;
  }

  Future<void> writeKioskMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kioskKey, enabled);
  }

  Future<String> readKioskPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) ?? '1234';
  }

  Future<void> writeKioskPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pin);
  }

  Future<int?> readDisplayGroupId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_groupFilterKey);
  }

  Future<void> writeDisplayGroupId(int? groupId) async {
    final prefs = await SharedPreferences.getInstance();
    if (groupId == null) {
      await prefs.remove(_groupFilterKey);
    } else {
      await prefs.setInt(_groupFilterKey, groupId);
    }
  }

  Future<StoredSession?> readSession() async {
    final token = await _secure.read(key: _tokenKey);
    final username = await _secure.read(key: _usernameKey);
    final password = await _secure.read(key: _passwordKey);
    final expires = await _secure.read(key: _expiresKey);
    if (token == null || username == null || password == null) return null;
    return StoredSession(
      token: token,
      username: username,
      password: password,
      expiresAt: expires == null ? null : DateTime.tryParse(expires)?.toUtc(),
    );
  }

  Future<void> writeSession(StoredSession session) async {
    await _secure.write(key: _tokenKey, value: session.token);
    await _secure.write(key: _usernameKey, value: session.username);
    await _secure.write(key: _passwordKey, value: session.password);
    await _secure.write(
      key: _expiresKey,
      value: session.expiresAt?.toIso8601String(),
    );
  }

  Future<void> clearSession() async {
    await _secure.delete(key: _tokenKey);
    await _secure.delete(key: _usernameKey);
    await _secure.delete(key: _passwordKey);
    await _secure.delete(key: _expiresKey);
  }
}

class StoredSession {
  const StoredSession({
    required this.token,
    required this.username,
    required this.password,
    this.expiresAt,
  });

  final String token;
  final String username;
  final String password;
  final DateTime? expiresAt;
}
