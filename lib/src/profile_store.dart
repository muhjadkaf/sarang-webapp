import 'package:shared_preferences/shared_preferences.dart';

/// Persisted animation profile selection keyed per host login/name.
class ProfileStore {
  static String keyFor(String? loginOrName) =>
      'theater.profile.${loginOrName ?? 'host'}';

  static Future<void> save(String? loginOrName, String profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFor(loginOrName), profile);
  }

  static Future<String?> load(String? loginOrName) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyFor(loginOrName));
  }
}