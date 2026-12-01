import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/food_log.dart';

class FeedProvider extends ChangeNotifier {
  FeedProvider(this.api);

  final ApiClient api;
  final List<FoodLog> items = [];
  bool isLoading = false;
  bool hasMore = true;
  String? error;
  int _nextPage = 1;

  Future<void> refresh() => _load(reset: true);

  Future<void> loadMore() {
    if (isLoading || !hasMore) return Future.value();
    return _load();
  }

  Future<void> _load({bool reset = false}) async {
    isLoading = true;
    error = null;
    notifyListeners();

    final page = reset ? 1 : _nextPage;
    try {
      final res = await api.get('/feed', query: {'page': '$page'});
      final list = (res['data'] as List)
          .map((e) => FoodLog.fromJson(e as Map<String, dynamic>))
          .toList();
      if (reset) items.clear();
      items.addAll(list);

      final meta = res['meta'] as Map<String, dynamic>?;
      final lastPage = (meta?['last_page'] as num?)?.toInt() ?? page;
      hasMore = page < lastPage;
      _nextPage = page + 1;
    } on ApiException catch (e) {
      error = e.message;
    }

    isLoading = false;
    notifyListeners();
  }
}