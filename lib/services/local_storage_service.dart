import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/post.dart';

class LocalStorageService {
  static const String keyPosts = "cached_posts";
  static const String keyTimestamp = "last_refresh";

  // Save posts
  static Future<void> savePosts(List<Post> posts) async {
    final prefs = await SharedPreferences.getInstance();
    final listJson = posts.map((p) => p.toJson()).toList();
    prefs.setString(keyPosts, jsonEncode(listJson));
  }

  // Load cached posts
  static Future<List<Post>?> loadCachedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(keyPosts);
    if (jsonStr == null) return null;

    final List decoded = jsonDecode(jsonStr);
    return decoded.map((e) => Post.fromJson(e)).toList();
  }

  // Save timestamp
  static Future<void> saveLastRefresh(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(keyTimestamp, dt.toIso8601String());
  }

  // Load timestamp
  static Future<DateTime?> loadLastRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(keyTimestamp);
    if (str == null) return null;
    return DateTime.tryParse(str);
  }

  // Clear all
  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.remove(keyPosts);
    prefs.remove(keyTimestamp);
  }
}
