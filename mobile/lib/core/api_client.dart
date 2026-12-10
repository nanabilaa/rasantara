import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, List<String>> fieldErrors;

  ApiException(this.statusCode, this.message, [this.fieldErrors = const {}]);

  @override
  String toString() => message;
}

class ApiClient {
  String? token;
  void Function()? onUnauthorized;

  Map<String, String> get headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.baseUrl}$path').replace(queryParameters: query);

  // --- FITUR EXPLORE & SEARCH ---
  Future<dynamic> getExplore({int page = 1}) async {
    return await get('/explore/food-logs?page=$page');
  }

  Future<dynamic> searchUsers(String query) async {
    return await get('/search/users?q=$query');
  }

  Future<dynamic> searchFoodLogs(String query) async {
    return await get('/search/food-logs?q=$query');
  }

  Future<dynamic> getHashtags() async {
    return await get('/hashtags');
  }

  Future<dynamic> getFoodLogsByHashtag(String tag, {int page = 1}) async {
    final clean = tag.replaceFirst(RegExp(r'^#+'), '').trim();
    return await get('/hashtags/$clean/food-logs', query: {'page': '$page'});
  }

  // --- FITUR DETAIL & KOMENTAR ---
  Future<dynamic> getFoodLogs() async {
    return await get('/food-logs');
  }

  Future<dynamic> getFoodLogDetail(int id) async {
    return await get('/food-logs/$id');
  }

  Future<dynamic> getComments(int foodLogId) async {
    return await get('/food-logs/$foodLogId/comments');
  }

  Future<dynamic> postComment(int foodLogId, String content) async {
    return await post('/food-logs/$foodLogId/comments', {'content': content});
  }

  Future<dynamic> updateComment(int commentId, String content) async {
    return await put('/comments/$commentId', {'content': content});
  }

  Future<dynamic> deleteComment(int commentId) async {
    return await delete('/comments/$commentId');
  }

  Future<dynamic> likeFoodLog(int foodLogId) async {
    return await post('/food-logs/$foodLogId/like', {});
  }

  Future<dynamic> unlikeFoodLog(int foodLogId) async {
    return await delete('/food-logs/$foodLogId/like');
  }

  Future<dynamic> getBookmarks({int page = 1}) async {
    return await get('/bookmarks', query: {'page': '$page'});
  }

  Future<dynamic> bookmarkFoodLog(int foodLogId) async {
    return await post('/food-logs/$foodLogId/bookmark', {});
  }

  Future<dynamic> unbookmarkFoodLog(int foodLogId) async {
    return await delete('/food-logs/$foodLogId/bookmark');
  }

  Future<dynamic> deleteFoodLog(int id) async {
    return await delete('/food-logs/$id');
  }

  // --- FITUR CREATE FOOD LOG (MULTIPART UNTUK FOTO) ---
  Future<Map<String, dynamic>> createFoodLogMultipart({
    required String foodName,
    required String place,
    required String review,
    required int rating,
    required bool isPublic,
    required String date,
    XFile? photo,
    List<String> hashtags = const [],
  }) async {
    final request = http.MultipartRequest('POST', _uri('/food-logs'))
      ..headers['Accept'] = 'application/json'
      ..fields['food_name'] = foodName
      ..fields['place_name'] = place
      ..fields['review'] = review
      ..fields['rating'] = rating.toString()
      ..fields['visibility'] = isPublic ? 'public' : 'private'
      ..fields['eaten_at'] = date.split('T').first;

    for (var i = 0; i < hashtags.length; i++) {
      request.fields['hashtags[$i]'] = hashtags[i];
    }

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (photo != null) {
      final bytes = await photo.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes('photo', bytes, filename: photo.name),
      );
    }

    return _send(
      () async => http.Response.fromStream(await request.send()),
      isWrite: true,
    );
  }

  Future<Map<String, dynamic>> updateFoodLogMultipart({
    required int id,
    required String foodName,
    required String place,
    required String review,
    required int rating,
    required bool isPublic,
    required String date,
    XFile? photo,
    List<String> hashtags = const [],
  }) async {
    final request = http.MultipartRequest('POST', _uri('/food-logs/$id'))
      ..headers['Accept'] = 'application/json'
      ..fields['_method'] = 'PATCH'
      ..fields['food_name'] = foodName
      ..fields['place_name'] = place
      ..fields['review'] = review
      ..fields['rating'] = rating.toString()
      ..fields['visibility'] = isPublic ? 'public' : 'private'
      ..fields['eaten_at'] = date.split('T').first;

    for (var i = 0; i < hashtags.length; i++) {
      request.fields['hashtags[$i]'] = hashtags[i];
    }

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (photo != null) {
      final bytes = await photo.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes('photo', bytes, filename: photo.name),
      );
    }

    return _send(
      () async => http.Response.fromStream(await request.send()),
      isWrite: true,
    );
  }

  Future<Uint8List> fetchImageBytes(String url) async {
    final reqHeaders = <String, String>{};
    if (token != null && token!.isNotEmpty) {
      reqHeaders['Authorization'] = 'Bearer $token';
    }
    final response = await http
        .get(Uri.parse(url), headers: reqHeaders)
        .timeout(const Duration(seconds: 20));

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        response.bodyBytes.isNotEmpty) {
      return response.bodyBytes;
    }

    throw ApiException(response.statusCode, 'Gagal memuat foto (${response.statusCode})');
  }

  Future<Map<String, dynamic>> updateFoodLogPhoto({
    required int id,
    required XFile photo,
  }) async {
    final request = http.MultipartRequest('POST', _uri('/food-logs/$id'))
      ..headers['Accept'] = 'application/json'
      ..fields['_method'] = 'PATCH';

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final bytes = await photo.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes('photo', bytes, filename: photo.name),
    );

    return _send(
      () async => http.Response.fromStream(await request.send()),
      isWrite: true,
    );
  }

  // --- FITUR PROFIL & FOLLOW ---
  Future<dynamic> getMyProfile() async {
    return await get('/me');
  }

  Future<dynamic> getUserProfile(int userId) async {
    return await get('/users/$userId');
  }

  Future<dynamic> getUserFoodLogs(int userId, {int page = 1}) async {
    return await get('/users/$userId/food-logs', query: {'page': '$page'});
  }

  Future<Map<String, dynamic>> updateProfileMultipart({
    required String name,
    required String username,
    String? bio,
    XFile? avatar,
  }) async {
    final request = http.MultipartRequest('POST', _uri('/profile'))
      ..headers['Accept'] = 'application/json'
      ..fields['_method'] = 'PATCH'
      ..fields['name'] = name
      ..fields['username'] = username
      ..fields['bio'] = bio ?? '';

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (avatar != null) {
      final bytes = await avatar.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes('avatar', bytes, filename: avatar.name),
      );
    }

    return _send(() async => http.Response.fromStream(await request.send()));
  }

  Future<dynamic> followUser(int userId) async {
    return await post('/users/$userId/follow', {});
  }

  Future<dynamic> unfollowUser(int userId) async {
    return await delete('/users/$userId/follow');
  }

  Future<dynamic> getUserFollowers(int userId) async {
    return await get('/users/$userId/followers');
  }

  Future<dynamic> getUserFollowing(int userId) async {
    return await get('/users/$userId/following');
  }

  // --- FITUR NOTIFIKASI ---
  Future<dynamic> getNotifications() async {
    return await get('/notifications');
  }

  Future<dynamic> getUnreadNotifCount() async {
    return await get('/notifications/unread-count');
  }

  Future<dynamic> markNotifRead(String id) async {
    return await patch('/notifications/$id/read', {});
  }

  Future<dynamic> markAllNotifsRead() async {
    return await patch('/notifications/read-all', {});
  }

  Future<dynamic> deleteNotification(String id) async {
    return await delete('/notifications/$id');
  }

  // --- FUNGSI HTTP DASAR ---
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _send(() => http.get(_uri(path, query), headers: headers));
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) {
    return _send(
      () => http.post(_uri(path), headers: headers, body: jsonEncode(body)),
      isWrite: true,
    );
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) {
    return _send(
      () => http.put(_uri(path), headers: headers, body: jsonEncode(body)),
      isWrite: true,
    );
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) {
    return _send(
      () => http.patch(_uri(path), headers: headers, body: jsonEncode(body)),
      isWrite: true,
    );
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(
      () => http.delete(_uri(path), headers: headers),
      isWrite: true,
    );
  }

  // --- HANDLER ERROR TERPUSAT ---
  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    bool isWrite = false,
  }) async {
    http.Response res;
    try {
      res = await request().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException(
        0,
        isWrite
            ? 'Butuh koneksi internet'
            : 'Tidak bisa terhubung ke server. Periksa koneksi internetmu.',
      );
    }

    Map<String, dynamic> data = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401) onUnauthorized?.call();

    // Menerjemahkan error dari Laravel
    final errors = <String, List<String>>{};
    if (data['errors'] is Map) {
      (data['errors'] as Map).forEach((key, value) {
        if (value is List) {
          errors[key.toString()] = value.map((e) => e.toString()).toList();
        }
      });
    }

    var message = data['message']?.toString() ?? 'Terjadi kesalahan (${res.statusCode}).';
    
    // Jika error bawaan Laravel "validation.required" muncul, kita ubah jadi bahasa yang enak dibaca
    if (message == 'validation.required' || message.contains('validation.')) {
      message = 'Data yang dikirim belum lengkap atau tidak valid.';
    }
    
    if (errors.isNotEmpty && errors.values.first.isNotEmpty) {
      message = errors.values.first.first;
    }
    
    throw ApiException(res.statusCode, message, errors);
  }
}