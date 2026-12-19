import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Tiny JSON-text file store in the app's private folder.
/// Writes are atomic (temp file, then rename).
class JsonStore {
  JsonStore._(this._dir);
  final Directory _dir;

  static Future<JsonStore> open() async {
    final d = await getApplicationSupportDirectory();
    await d.create(recursive: true);
    return JsonStore._(d);
  }

  Future<String?> read(String name) async {
    try {
      final f = File('${_dir.path}/$name');
      if (await f.exists()) return await f.readAsString();
    } catch (_) {}
    return null;
  }

  Future<void> write(String name, String text) async {
    final tmp = File('${_dir.path}/$name.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename('${_dir.path}/$name');
  }
}
