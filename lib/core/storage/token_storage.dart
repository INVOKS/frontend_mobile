import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/models/auth_model.dart';
import '../network/api_client.dart';

const String invoksUserKey = 'invoks_user';

class TokenStorage {
  TokenStorage({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  Future<void> saveSession({
    required String token,
    required AuthUser user,
  }) async {
    final prefs = await _prefsProvider();
    await prefs.setString(invoksTokenKey, token);
    await prefs.setString(invoksUserKey, jsonEncode(user.toJson()));
  }

  Future<void> saveUser(AuthUser user) async {
    final prefs = await _prefsProvider();
    await prefs.setString(invoksUserKey, jsonEncode(user.toJson()));
  }

  Future<String?> getToken() async {
    final prefs = await _prefsProvider();
    final token = prefs.getString(invoksTokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token.trim();
  }

  Future<AuthUser?> getUser() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(invoksUserKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthUser.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> clear() async {
    final prefs = await _prefsProvider();
    await prefs.remove(invoksTokenKey);
    await prefs.remove(invoksUserKey);
  }
}
