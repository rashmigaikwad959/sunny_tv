import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'storage.dart';

/// Favourites, recents and "no audio" flags. Only stable channel IDs are
/// stored, so everything is independent of catalog updates.
class UserData extends ChangeNotifier {
  UserData._(this._store, this._fav, this._recent, this._bad);
  final JsonStore _store;
  final List<String> _fav;
  final List<String> _recent;
  final Map<String, int> _bad; // channel id -> epoch millis when flagged
  static const _maxRecent = 20;
  static const _badHours = 4; // flags expire so a fixed channel gets re-tested

  static Future<UserData> load(JsonStore s) async {
    List<String> readIds(String? text) {
      if (text == null) return [];
      try {
        final j = jsonDecode(text);
        final l = j is Map ? j['ids'] : null;
        if (l is List) return l.whereType<String>().toList();
      } catch (_) {}
      return [];
    }

    Map<String, int> readBad(String? text) {
      final out = <String, int>{};
      if (text == null) return out;
      try {
        final j = jsonDecode(text);
        final m = j is Map ? j['bad'] : null;
        if (m is Map) {
          m.forEach((k, v) {
            if (k is String && v is int) out[k] = v;
          });
        }
      } catch (_) {}
      return out;
    }

    return UserData._(
      s,
      readIds(await s.read('favourites.json')),
      readIds(await s.read('recents.json')),
      readBad(await s.read('noaudio.json')),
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
    _save('favourites.json', {'ids': _fav});
    return !removed;
  }

  void markWatched(String id) {
    _recent.remove(id);
    _recent.insert(0, id);
    if (_recent.length > _maxRecent) _recent.removeRange(_maxRecent, _recent.length);
    notifyListeners();
    _save('recents.json', {'ids': _recent});
  }

  /// True if this channel was recently found to have no audio.
  bool isBad(String id) {
    final t = _bad[id];
    if (t == null) return false;
    return DateTime.now().millisecondsSinceEpoch - t < _badHours * 3600 * 1000;
  }

  void markBad(String id) {
    _bad[id] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    _save('noaudio.json', {'bad': _bad});
  }

  void clearBad(String id) {
    if (_bad.remove(id) != null) {
      notifyListeners();
      _save('noaudio.json', {'bad': _bad});
    }
  }

  Future<void> _save(String file, Object data) async {
    try {
      await _store.write(file, jsonEncode(data));
    } catch (_) {}
  }
}
