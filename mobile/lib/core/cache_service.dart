import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const feedKey = 'cache_feed';
  static const exploreKey = 'cache_explore';
  static const myFoodLogsKey = 'cache_my_food_logs';
  static const userKey = 'cache_user';
  static const tokenKey = 'cache_auth_token';
  static const hashtagsKey = 'cache_hashtags';

  static String hashtagPostsKey(String tag) =>
      'cache_hashtag_${tag.replaceFirst(RegExp(r'^#+'), '').trim().toLowerCase()}';

  static Future<void> saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  static Future<String?> loadString(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  static Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  static Future<void> saveJson(String key, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> loadJson(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
