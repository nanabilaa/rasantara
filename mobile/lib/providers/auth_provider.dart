import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/api_client.dart';
import '../core/cache_service.dart';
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
    String? saved;
    try {
      saved = await _storage.read(key: _tokenKey);
    } catch (_) {}
    saved ??= await CacheService.loadString(CacheService.tokenKey);
    if (saved == null || saved.isEmpty) {
      status = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }
    api.token = saved;
    try {
      final res = await api.get('/me');
      final userJson = res['user'] as Map<String, dynamic>;
      user = AppUser.fromJson(userJson);
      await CacheService.saveJson(CacheService.userKey, userJson);
      status = AuthStatus.loggedIn;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 0) {
        final cachedUser = await CacheService.loadJson(CacheService.userKey);
        if (cachedUser != null) {
          user = AppUser.fromJson(cachedUser);
        }
        status = AuthStatus.loggedIn;
        notifyListeners();
      } else if (e.statusCode != 401) {
        // 401 sudah ditangani _handleUnauthorized (token dihapus)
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

  Future<void> updateUser(Map<String, dynamic> userJson) async {
    user = AppUser.fromJson(userJson);
    await CacheService.saveJson(CacheService.userKey, userJson);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.post('/logout', {});
    } catch (_) {}
    await _clearSession();
  }

  Future<void> _saveSession(Map<String, dynamic> res) async {
    final token = res['token'] as String;
    try {
      await _storage.write(key: _tokenKey, value: token);
    } catch (_) {}
    await CacheService.saveString(CacheService.tokenKey, token);
    api.token = token;
    final userJson = res['user'] as Map<String, dynamic>;
    user = AppUser.fromJson(userJson);
    await CacheService.saveJson(CacheService.userKey, userJson);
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
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {}
    await CacheService.remove(CacheService.tokenKey);
    await CacheService.remove(CacheService.userKey);
    notifyListeners();
  }
}