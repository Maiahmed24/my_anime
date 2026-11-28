import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// Stores anime IDs (not names) per logged-in user.
/// IDs are unique and stable; names can change, repeat, or differ by language.
class FavouritesService {
  FavouritesService(this._prefs, this._auth);
  final SharedPreferences _prefs;
  final AuthService _auth;

  String get _key => 'fav_${_auth.currentUser}';

  List<String> getIds() => List<String>.from(_prefs.getStringList(_key) ?? []);

  bool isFav(String id) => getIds().contains(id);

  Future<void> toggle(String id) async {
    final ids = getIds();
    ids.contains(id) ? ids.remove(id) : ids.add(id);
    await _prefs.setStringList(_key, ids);
  }

  Future<void> remove(String id) async {
    final ids = getIds()..remove(id);
    await _prefs.setStringList(_key, ids);
  }
}