import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'catalog.dart';
import 'storage.dart';
import 'user_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep memory low on a 2 GB TV: small image cache, no disk caching.
  PaintingBinding.instance.imageCache
    ..maximumSize = 60
    ..maximumSizeBytes = 24 << 20;

  await SystemChrome.setPreferredOrientations(
    [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final store = await JsonStore.open();
  final user = await UserData.load(store);
  final catalog = CatalogController(store);
  await catalog.loadLocal(); // cached or bundled: quick, works offline

  runApp(SunnyApp(catalog: catalog, user: user));

  catalog.refreshRemote(); // background, never blocks startup
}
