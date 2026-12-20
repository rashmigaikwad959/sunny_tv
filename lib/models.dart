import 'dart:convert';

const kCategories = ['news', 'music', 'movies', 'entertainment', 'sports'];
const kLanguages = ['marathi', 'hindi', 'english'];

/// Marathi first, then Hindi, then English.
int langRank(String l) {
  final i = kLanguages.indexOf(l);
  return i < 0 ? kLanguages.length : i;
}

String titleCase(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

bool _isHttps(String u) {
  final p = Uri.tryParse(u);
  return p != null && p.scheme == 'https' && p.host.isNotEmpty;
}

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.category,
    required this.language,
    required this.urls,
    this.logo,
    this.trust = 'community',
  });

  /// Stable ID. Favourites and recents are stored by this value only.
  final String id;
  final String name;
  final String category;
  final String language;
  final String trust;

  /// Primary stream first, then fallbacks tried in order.
  final List<String> urls;
  final String? logo;

  static Channel? tryParse(Object? raw) {
    if (raw is! Map) return null;
    String? str(String k) {
      final v = raw[k];
      return (v is String && v.trim().isNotEmpty) ? v.trim() : null;
    }

    final id = str('id');
    final name = str('name');
    final cat = str('category')?.toLowerCase();
    final lang = str('language')?.toLowerCase();
    final main = str('streamUrl');
    if (id == null || name == null || cat == null || lang == null || main == null) {
      return null;
    }
    if (!kCategories.contains(cat) || !kLanguages.contains(lang)) return null;
    if (!_isHttps(main)) return null;

    final urls = <String>[main];
    final fb = raw['fallbackUrls'];
    if (fb is List) {
      for (final u in fb) {
        if (u is String && _isHttps(u) && !urls.contains(u)) urls.add(u);
      }
    }
    final logo = str('logo');
    return Channel(
      id: id,
      name: name,
      category: cat,
      language: lang,
      urls: urls,
      logo: (logo != null && _isHttps(logo)) ? logo : null,
      trust: str('trust') ?? 'community',
    );
  }
}

/// Validates a catalog JSON text. Returns null if structurally invalid or
/// if no channel survives validation. Bad individual entries are dropped.
List<Channel>? parseCatalog(String text) {
  try {
    final j = jsonDecode(text);
    if (j is! Map || j['schemaVersion'] != 1) return null;
    final list = j['channels'];
    if (list is! List) return null;
    final seen = <String>{};
    final out = <Channel>[];
    for (final e in list) {
      final c = Channel.tryParse(e);
      if (c != null && seen.add(c.id)) out.add(c);
    }
    return out.isEmpty ? null : out;
  } catch (_) {
    return null;
  }
}
