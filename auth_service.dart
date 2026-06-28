import 'package:hive/hive.dart';

import '../core/constants/app_constants.dart';

class AuthService {
  Box get _users => Hive.box(AppConstants.hiveUserBox);
  Box get _session => Hive.box(AppConstants.hiveSessionBox);

  bool get isLoggedIn => _session.get('email') != null;
  String? get currentUserEmail => _session.get('email') as String?;

  Future<bool> login(String email, String password) async {
    final user = _users.get(email.trim().toLowerCase()) as Map?;
    if (user == null || user['password'] != password) return false;
    await _session.put('email', email.trim().toLowerCase());
    return true;
  }

  Future<bool> signup({
    required String name,
    required String email,
    required String password,
    required String languageCode,
  }) async {
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) return false;
    await _users.put(key, {
      'name': name.trim(),
      'email': key,
      'password': password,
      'languageCode': languageCode,
    });
    await _session.put('email', key);
    return true;
  }

  Future<void> logout() => _session.clear();
}
