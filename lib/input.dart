import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Short OK press = select, long OK press = favourite.
/// Works for D-pad centre (select), Enter and gamepad A.
class OkDetector {
  OkDetector({
    required this.onShort,
    required this.onLong,
    this.holdTime = const Duration(milliseconds: 600),
  });
  final VoidCallback onShort;
  final VoidCallback onLong;
  final Duration holdTime;
  Timer? _timer;
  bool _down = false;
  bool _fired = false;

  static bool isOk(LogicalKeyboardKey k) =>
      k == LogicalKeyboardKey.select ||
      k == LogicalKeyboardKey.enter ||
      k == LogicalKeyboardKey.numpadEnter ||
      k == LogicalKeyboardKey.gameButtonA;

  KeyEventResult handle(KeyEvent e) {
    if (!isOk(e.logicalKey)) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      _down = true;
      _fired = false;
      _timer?.cancel();
      _timer = Timer(holdTime, () {
        if (_down) {
          _fired = true;
          onLong();
        }
      });
    } else if (e is KeyUpEvent) {
      _timer?.cancel();
      final isShort = _down && !_fired;
      _down = false;
      if (isShort) onShort();
    }
    // KeyRepeatEvent (key held): swallow.
    return KeyEventResult.handled;
  }

  void dispose() => _timer?.cancel();
}

/// Dedicated favourite keys: F on keyboard, Info / Menu on remotes.
bool isFavKey(LogicalKeyboardKey k) =>
    k == LogicalKeyboardKey.keyF ||
    k == LogicalKeyboardKey.contextMenu ||
    k == LogicalKeyboardKey.info ||
    k == LogicalKeyboardKey.gameButtonX;
