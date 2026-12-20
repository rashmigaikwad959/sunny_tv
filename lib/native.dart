import 'dart:io' show Platform;
import 'package:flutter/services.dart';

/// Thin bridge to Android-only helpers in MainActivity.kt.
class Native {
  static const _ch = MethodChannel('sunny_tv/native');

  static Future<void> playChime() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod<void>('playChime');
    } catch (_) {}
  }

  static Future<void> stopChime() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod<void>('stopChime');
    } catch (_) {}
  }

  /// true / false on Android; null where it can't be checked.
  static Future<bool?> audioActive() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _ch.invokeMethod<bool>('audioActive');
    } catch (_) {
      return null;
    }
  }
}
