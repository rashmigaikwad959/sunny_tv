import 'package:flutter/material.dart';
import 'app_scope.dart';
import 'catalog.dart';
import 'splash_screen.dart';
import 'user_data.dart';

class SunnyApp extends StatelessWidget {
  const SunnyApp({super.key, required this.catalog, required this.user});
  final CatalogController catalog;
  final UserData user;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      catalog: catalog,
      user: user,
      child: MaterialApp(
        title: 'Sunny TV',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const SplashScreen(),
      ),
    );
  }
}
