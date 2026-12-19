import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'storage.dart';

/// Favourites and recents. Only stable channel IDs are stored, so they are
/// completely independent of catalog updates.
class UserData extends ChangeNotifier {
  UserData._(this._store, this._fav, this._recent);
  final JsonStore _store;
  final List<String> _fav;
  final List<String> _recent;
  static const _maxRecent = 20;

  static Future<UserData> load(JsonStore s) async {
    List<String> read(String? text) {
      if (text == null) return [];
      try {
        final j = jsonDecode(text);
        final l = j is Map ? j['ids'] : null;
        if (l is List) return l.whereType<String>().toList();
      } catch (_) {}
      return [];
    }

    return UserData._(
      s,
      read(await s.read('favourites.json')),
      read(await s.read('recents.json')),
    );
  }

  List<String> get favIds => List.unmodifiable(_fav);
  List<String> get recentIds => List.unmodifiable(_recent);
  bool isFav(String id) => _fav.contains(id);

  /// Returns true if the channel is now a favourite.
  bool toggleFav(String id) {
    final removed = _fav.remove(id);
    if (!removed) _fav.insert(0, id);
    notifyListeners();
    _save('favourites.json', _fav);
    return !removed;
  }

  void markWatched(String id) {
    _recent.remove(id);
    _recent.insert(0, id);
    if (_recent.length > _maxRecent) _recent.removeRange(_maxRecent, _recent.length);
    notifyListeners();
    _save('recents.json', _recent);
  }

  Future<void> _save(String file, List<String> ids) async {
    try {
      await _store.write(file, jsonEncode({'ids': ids}));
    } catch (_) {}
  }
}
