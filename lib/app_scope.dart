import 'package:flutter/material.dart';
import 'catalog.dart';
import 'user_data.dart';

const kAccent = Color(0xFFFFB300);
const kBg = Color(0xFF0B0B10);

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.catalog,
    required this.user,
    required super.child,
  });
  final CatalogController catalog;
  final UserData user;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kBg,
      colorScheme: const ColorScheme.dark(primary: kAccent, surface: kBg),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF23232D),
        width: 420,
        contentTextStyle: TextStyle(fontSize: 18, color: Colors.white),
      ),
    );
