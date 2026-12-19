import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'app_scope.dart';
import 'input.dart';
import 'models.dart';
import 'widgets.dart';

/// Full-screen live player. Exactly one VideoPlayerController exists at a
/// time: the old one is detached and disposed before the next is created.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.channels, required this.index});
  final List<Channel> channels;
  final int index;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late int _i = widget.index;
  VideoPlayerController? _c;
  int _gen = 0; // bumps on every (re)start; stale async work bails out
  int _urlIdx = 0;
  bool _loading = true;
  bool _overlay = true;
  bool _failing = false;
  String? _error;
  Timer? _hide;
  late final OkDetector _ok = OkDetector(onShort: _onOkShort, onLong: _toggleFav);

  Channel get _ch => widget.channels[_i];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _play();
    });
  }

  @override
  void dispose() {
    _gen++;
    _hide?.cancel();
    _ok.dispose();
    final c = _c;
    _c = null;
    c?.removeListener(_onTick);
    c?.dispose();
    super.dispose();
  }

  Future<void> _play([int urlIdx = 0]) async {
    final gen = ++_gen;
    final ch = _ch;
    final old = _c;
    old?.removeListener(_onTick);
    setState(() {
      _c = null;
      _loading = true;
      _error = null;
      _failing = false;
    });
    _showOverlay();
    if (old != null) {
      await WidgetsBinding.instance.endOfFrame; // widget tree stops using it
      await old.dispose();
    }
    if (!mounted || gen != _gen) return;

    final c = VideoPlayerController.networkUrl(
      Uri.parse(ch.urls[urlIdx]),
      formatHint: VideoFormat.hls,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
    );
    _c = c;
    _urlIdx = urlIdx;
    try {
      await c.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || gen != _gen) return; // a newer _play disposes `c`
      c.addListener(_onTick);
      await c.play();
      if (!mounted || gen != _gen) return;
      setState(() => _loading = false);
      AppScope.of(context).user.markWatched(ch.id);
    } catch (_) {
      if (!mounted || gen != _gen) return;
      _fail(urlIdx);
    }
  }

  void _fail(int urlIdx) {
    if (urlIdx + 1 < _ch.urls.length) {
      _play(urlIdx + 1); // try the next fallback stream automatically
      return;
    }
    setState(() {
      _loading = false;
      _error = 'This channel is not responding right now.';
      _overlay = true;
    });
  }

  void _onTick() {
    final c = _c;
    if (c == null || !mounted) return;
    final v = c.value;
    if (v.hasError && !_failing) {
      _failing = true;
      _fail(_urlIdx);
      return;
    }
    final busy = !v.isInitialized || v.isBuffering;
    if (busy != _loading && _error == null) setState(() => _loading = busy);
  }

  void _showOverlay() {
    _hide?.cancel();
    if (mounted && !_overlay) setState(() => _overlay = true);
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted && _error == null) setState(() => _overlay = false);
    });
  }

  void _onOkShort() {
    if (_error != null) {
      _play();
    } else if (_overlay) {
      _hide?.cancel();
      setState(() => _overlay = false);
    } else {
      _showOverlay();
    }
  }

  void _switch(int delta) {
    final n = widget.channels.length;
    if (n < 2) return;
    _i = (_i + delta + n) % n;
    _play();
  }

  void _toggleFav() {
    if (!mounted) return;
    final added = AppScope.of(context).user.toggleFav(_ch.id);
    setState(() {});
    toast(context, added ? 'Added to Favourites' : 'Removed from Favourites');
    _showOverlay();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final r = _ok.handle(e);
    if (r == KeyEventResult.handled) return r;
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.channelUp ||
        k == LogicalKeyboardKey.pageUp ||
        k == LogicalKeyboardKey.mediaTrackNext) {
      _switch(1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.channelDown ||
        k == LogicalKeyboardKey.pageDown ||
        k == LogicalKeyboardKey.mediaTrackPrevious) {
      _switch(-1);
      return KeyEventResult.handled;
    }
    if (isFavKey(k)) {
      _toggleFav();
      return KeyEventResult.handled;
    }
    // Esc is for keyboards only. The remote's Back key is left to Android, which
    // pops this screen once. Handling it here as well made Back exit the app.
    if (k == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) {
      _showOverlay();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ch = _ch;
    final fav = AppScope.of(context).user.isFav(ch.id);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (c != null && c.value.isInitialized && _error == null)
              Center(
                child: AspectRatio(
                  aspectRatio: c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9,
                  child: VideoPlayer(c),
                ),
              ),
            if (_loading && _error == null)
              const Center(child: CircularProgressIndicator(color: kAccent)),
            if (_error != null)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 56, color: Colors.white54),
                    const SizedBox(height: 14),
                    Text(_error!, style: const TextStyle(fontSize: 24)),
                    const SizedBox(height: 8),
                    const Text(
                      'Press OK to retry  •  ▲ ▼ to change channel  •  Back to leave',
                      style: TextStyle(fontSize: 17, color: Colors.white60),
                    ),
                  ],
                ),
              ),
            if (_overlay || _error != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(56, 60, 56, 36),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xDD000000)],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ch.name,
                              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${titleCase(ch.language)}  •  ${titleCase(ch.category)}  •  '
                              '${_i + 1} / ${widget.channels.length}',
                              style: const TextStyle(fontSize: 18, color: Colors.white70),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              '▲ ▼ Change channel     OK Show / hide     Hold OK or F  Favourite     Back  Exit',
                              style: TextStyle(fontSize: 15, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        fav ? Icons.favorite : Icons.favorite_border,
                        color: fav ? kAccent : Colors.white54,
                        size: 36,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
