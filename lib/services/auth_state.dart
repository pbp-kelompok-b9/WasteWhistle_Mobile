import 'package:flutter/foundation.dart';

import 'api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._apiClient);

  final ApiClient _apiClient;
  String? _token;
  String? _username;
  bool _isStaff = false;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;
  bool get isStaff => isLoggedIn && _isStaff;

  Future<void> register(String username, String password1, String password2) =>
      _apiClient.registerAccount(
        username: username,
        password1: password1,
        password2: password2,
      );

  Future<void> login(String username, String password) async {
    final token = await _apiClient.obtainToken(username, password);
    _token = token;
    _username = username;
    try {
      _isStaff = await _apiClient.getCurrentUserIsStaff(token: token);
    } catch (_) {
      // Fail closed: a missing role response must never enable staff controls.
      _isStaff = false;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;
    try {
      await _apiClient.logout(token: current);
    } on ApiException {
      // Always clear local authentication even if the server token has expired.
    } finally {
      _token = null;
      _username = null;
      _isStaff = false;
      notifyListeners();
    }
  }
}
