import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

/// Holds the logged-in user's identity for the lifetime of the app session.
/// Screens read this via Provider to know the current role/username and to
/// log out.
class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool restoring = true;

  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _user != null;
  String get role => _user?['role'] ?? '';
  String get username => _user?['username'] ?? '';
  String get userId => _user?['id'] ?? '';

  Future<void> login(String username, String password) async {
    final user = await ApiService.instance.login(username, password);
    _user = user;
    notifyListeners();
  }

  Future<void> logout() async {
    await ApiService.instance.logout();
    _user = null;
    notifyListeners();
  }

  /// On cold start, rebuild the session from a stored JWT so the user isn't
  /// forced to log in every time they open the app. The server still
  /// verifies the token's signature and expiry on every real request; this
  /// just reads the (unverified) payload to know who's "logged in" for the UI.
  Future<void> tryRestoreSession() async {
    final token = await ApiService.instance.getToken();
    if (token != null) {
      final claims = _decodeJwtPayload(token);
      final exp = claims?['exp'];
      final notExpired = exp is int &&
          DateTime.fromMillisecondsSinceEpoch(exp * 1000).isAfter(DateTime.now());
      if (claims != null && notExpired) {
        _user = {
          'id': claims['user_id'],
          'username': claims['username'],
          'role': claims['role'],
        };
      } else {
        await ApiService.instance.clearToken();
      }
    }
    restoring = false;
    notifyListeners();
  }

  Map<String, dynamic>? _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      var payload = parts[1];
      payload = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
