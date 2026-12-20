import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';
import 'storage.dart';

/// Set at build time: --dart-define=CATALOG_URL=https://raw.githubusercontent.com/...
const kCatalogUrl = String.fromEnvironment('CATALOG_URL');

class CatalogController extends ChangeNotifier {
  CatalogController(this._store);
  final JsonStore _store;

  List<Channel> channels = const [];
  Map<String, Channel> byId = const {};
  String? _raw;

  void _set(List<Channel> list) {
    // Marathi, then Hindi, then English; original catalog order kept within each.
    final order = {for (var i = 0; i < list.length; i++) list[i].id: i};
    final sorted = [...list]..sort((a, b) {
        final r = langRank(a.language) - langRank(b.language);
        return r != 0 ? r : order[a.id]! - order[b.id]!;
      });
    channels = sorted;
    byId = {for (final c in sorted) c.id: c};
    notifyListeners();
  }

  /// Fast, offline: last valid cached catalog, else the bundled seed.
  Future<void> loadLocal() async {
    final cached = await _store.read('catalog_cache.json');
    var list = cached == null ? null : parseCatalog(cached);
    if (list != null) {
      _raw = cached;
    } else {
      final seed = await rootBundle.loadString('assets/channels.seed.json');
      list = parseCatalog(seed) ?? const <Channel>[];
    }
    _set(list);
  }

  /// Background refresh. Any failure silently keeps the current catalog.
  Future<void> refreshRemote() async {
    if (kCatalogUrl.isEmpty) return;
    final body = await _fetch(kCatalogUrl);
    if (body == null || body == _raw) return;
    final list = parseCatalog(body);
    if (list == null) return; // invalid: keep previous
    try {
      await _store.write('catalog_cache.json', body);
    } catch (_) {}
    _raw = body;
    _set(list);
  }

  Future<String?> _fetch(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 8));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 10));
      return body.length > (1 << 20) ? null : body;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
