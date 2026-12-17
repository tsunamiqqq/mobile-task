import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';

abstract class CacheStore {
  dynamic get(String key);
  Future<void> put(String key, dynamic value);
  Future<void> delete(String key);
  Future<void> clear();
}

class HiveCacheStore implements CacheStore {
  final Box<dynamic> _box;

  HiveCacheStore(this._box);

  @override
  dynamic get(String key) => _box.get(key);

  @override
  Future<void> put(String key, dynamic value) => _box.put(key, value);

  @override
  Future<void> delete(String key) => _box.delete(key);

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}

class MemoryCacheStore implements CacheStore {
  final Map<String, dynamic> _data = {};

  @override
  dynamic get(String key) => _data[key];

  @override
  Future<void> put(String key, dynamic value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }

  @override
  Future<void> clear() async {
    _data.clear();
  }
}

typedef ConnectivityChecker = Future<List<ConnectivityResult>> Function();

class CacheService {
  static const String boxName = 'mini_social_cache_v1';
  static const String feedPostsKey = 'cached_feed_posts';
  static const String feedUpdatedAtKey = 'cached_feed_updated_at';
  static const String cachedUserKey = 'cached_current_user';

  final CacheStore _store;
  final Connectivity? _connectivity;
  final ConnectivityChecker? _customChecker;
  final StreamController<bool> _offlineStreamController =
      StreamController<bool>.broadcast();

  bool _simulateOffline = false;
  bool _hasNetworkConnection = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  CacheService({
    required this._store,
    this._connectivity,
    ConnectivityChecker? connectivityChecker,
  }) : _customChecker = connectivityChecker {
    if (_connectivity != null) {
      _connectivitySubscription =
          _connectivity.onConnectivityChanged.listen((results) {
        _hasNetworkConnection = _resultsIndicateOnline(results);
        _offlineStreamController.add(isOfflineNow);
      });
    }
  }

  bool get simulateOffline => _simulateOffline;

  bool get isOfflineNow => _simulateOffline || !_hasNetworkConnection;

  Stream<bool> get onOfflineChanged => _offlineStreamController.stream;

  void setSimulateOffline(bool value) {
    if (_simulateOffline == value) {
      return;
    }
    _simulateOffline = value;
    _offlineStreamController.add(isOfflineNow);
  }

  Future<bool> hasConnection() async {
    if (_simulateOffline) {
      return false;
    }
    try {
      final results = _customChecker != null
          ? await _customChecker()
          : await (_connectivity ?? Connectivity()).checkConnectivity();
      _hasNetworkConnection = _resultsIndicateOnline(results);
      return _hasNetworkConnection;
    } catch (_) {
      return _hasNetworkConnection;
    }
  }

  bool _resultsIndicateOnline(List<ConnectivityResult> results) {
    if (results.isEmpty) {
      return false;
    }
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> saveJson(String key, Object value) async {
    await _store.put(key, jsonEncode(value));
  }

  T? readJson<T>(String key) {
    final raw = _store.get(key);
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is T) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveFeedTimestamp(DateTime time) async {
    await _store.put(feedUpdatedAtKey, time.toIso8601String());
  }

  DateTime? getFeedTimestamp() {
    final raw = _store.get(feedUpdatedAtKey);
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  Future<void> savePostComments(int postId, List<Map<String, dynamic>> comments) {
    return saveJson('post_comments_$postId', comments);
  }

  List<Map<String, dynamic>>? getPostComments(int postId) {
    final decoded = readJson<List<dynamic>>('post_comments_$postId');
    if (decoded == null) {
      return null;
    }
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> saveUserPosts(int userId, List<Map<String, dynamic>> posts) {
    return saveJson('user_posts_$userId', posts);
  }

  List<Map<String, dynamic>>? getUserPosts(int userId) {
    final decoded = readJson<List<dynamic>>('user_posts_$userId');
    if (decoded == null) {
      return null;
    }
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> clearAll() async {
    await _store.clear();
  }

  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    await _offlineStreamController.close();
  }
}