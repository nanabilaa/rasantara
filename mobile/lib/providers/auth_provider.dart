import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/api_client.dart';
import '../models/app_user.dart';

enum AuthStatus { unknown, loggedOut, loggedIn }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.api) {
    api.onUnauthorized = _handleUnauthorized;
  }

  final ApiClient api;
  final _storage = const FlutterSecureStorage();
  static const _tokenKey = 'auth_token';

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;

  // Dipanggil saat aplikasi dibuka: cek token tersimpan masih berlaku atau tidak.
  Future<void> restoreSession() async {
    final saved = await _storage.read(key: _tokenKey);
    if (saved == null) {
      status = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }
    api.token = saved;
    try {
      final res = await api.get('/me');
      user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
      status = AuthStatus.loggedIn;
      notifyListeners();
    } on ApiException catch (e) {
      // 401 sudah ditangani _handleUnauthorized (token dihapus)
      if (e.statusCode != 401) {
        api.token = null;
        status = AuthStatus.loggedOut;
        notifyListeners();
      }
    }
  }

  Future<void> login(String email, String password) async {
    final res = await api.post('/login', {
      'email': email,
      'password': password,
    });
    await _saveSession(res);
  }

  Future<void> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final res = await api.post('/register', {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      // Backend mewajibkan konfirmasi sandi, desain tidak punya kolomnya,
      // jadi dikirim sama dengan sandi.
      'password_confirmation': password,
    });
    await _saveSession(res);
  }

  Future<void> logout() async {
    try {
      await api.post('/logout', {});
    } catch (_) {}
    await _clearSession();
  }

  Future<void> _saveSession(Map<String, dynamic> res) async {
    final token = res['token'] as String;
    await _storage.write(key: _tokenKey, value: token);
    api.token = token;
    user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    status = AuthStatus.loggedIn;
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (status == AuthStatus.loggedOut) return;
    _clearSession();
  }

  Future<void> _clearSession() async {
    api.token = null;
    user = null;
    status = AuthStatus.loggedOut;
    await _storage.delete(key: _tokenKey);
    notifyListeners();
  }
}