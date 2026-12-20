import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'app_scope.dart';
import 'home_shell.dart';
import 'native.dart';

/// Set to false to silence the startup chime.
const kStartupSound = true;
const _kSplashMs = 2800;

double _seg(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();

/// Original Sunny TV intro: sun rises, rays burst, logo spreads in, zoom + fade to Home.
/// Any key press or tap skips it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _kSplashMs),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) _go();
    });
  VideoPlayerController? _chime;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _playChime();
  }

  @override
  void dispose() {
    final p = _chime;
    _chime = null;
    p?.dispose();
    _c.dispose();
    super.dispose();
  }

  // Audio-only asset played through the existing video_player: no extra dependency.
  // Any failure is ignored; the intro simply plays silently.
  Future<void> _playChime() async {
    if (!kStartupSound) return;
    if (Platform.isAndroid) {
      await Native.playChime(); // Android MediaPlayer: reliable and loud enough
      return;
    }
    try {
      final p = VideoPlayerController.asset(
        'assets/sunny_chime.wav',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _chime = p;
      await p.initialize().timeout(const Duration(seconds: 3));
      if (_chime != p) return; // screen already left; dispose() handled it
      await p.setVolume(0.8);
      await p.play();
    } catch (_) {}
  }

  void _go() {
    if (_left || !mounted) return;
    _left = true;
    Native.stopChime(); // no-op if it already finished
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const HomeShell(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, e) {
          final k = e.logicalKey;
          // Leave Back/Esc to the system.
          if (k == LogicalKeyboardKey.goBack || k == LogicalKeyboardKey.escape) {
            return KeyEventResult.ignored;
          }
          if (e is KeyDownEvent) {
            _go();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _go,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final textT = _seg(t, 0.45, 0.85);
              final textOp = _seg(t, 0.45, 0.70);
              final exit = _seg(t, 0.86, 1.0);
              return Opacity(
                opacity: 1 - exit,
                child: Transform.scale(
                  scale: 1 + 0.10 * Curves.easeIn.transform(exit),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _SunPainter(t)),
                      Align(
                        alignment: const Alignment(0, 0.42),
                        child: Opacity(
                          opacity: textOp,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'SUNNY TV',
                                style: TextStyle(
                                  fontSize: 76,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing:
                                      30 - 22 * Curves.easeOutCubic.transform(textT),
                                  shadows: [
                                    Shadow(
                                      color: kAccent.withAlpha((170 * textOp).round()),
                                      blurRadius: 34,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Live TV made by Sunny Gaikwad',
                                style: TextStyle(
                                  fontSize: 24,
                                  letterSpacing: 3,
                                  color: Colors.white.withAlpha((140 * textOp).round()),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.40);
    final base = size.shortestSide;
    final fade = _seg(t, 0.0, 0.18);
    final sunT = Curves.easeOutBack.transform(_seg(t, 0.0, 0.30));
    final r = base * 0.10 * sunT;

    // soft glow
    final gr = base * 0.40 * (0.4 + 0.6 * sunT);
    canvas.drawCircle(
      c,
      gr,
      Paint()
        ..shader = RadialGradient(
          colors: [kAccent.withAlpha((120 * fade).round()), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: gr)),
    );

    // rays burst outward while slowly turning
    final rayT = Curves.easeOutCubic.transform(_seg(t, 0.15, 0.55));
    final rot = rayT * 0.5;
    final ray = Paint()
      ..color = kAccent.withAlpha((255 * fade).round())
      ..strokeWidth = base * 0.012
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = 2 * math.pi * i / 16 + rot;
      final dir = Offset(math.cos(a), math.sin(a));
      final inner = r * 1.35;
      final outer = r * (1.35 + (i.isEven ? 1.1 : 0.6) * rayT);
      canvas.drawLine(c + dir * inner, c + dir * outer, ray);
    }

    // sun disc + highlight
    canvas.drawCircle(c, r, Paint()..color = kAccent);
    canvas.drawCircle(
      c + Offset(-r * 0.3, -r * 0.3),
      r * 0.5,
      Paint()..color = Colors.white.withAlpha((60 * fade).round()),
    );
  }

  @override
  bool shouldRepaint(_SunPainter old) => old.t != t;
}
