import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_scope.dart';
import 'input.dart';
import 'models.dart';

void toast(BuildContext context, String message) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.clearSnackBars();
  m?.showSnackBar(SnackBar(
    content: Text(message),
    duration: const Duration(milliseconds: 1400),
  ));
}

LinearGradient _gradientFor(String name) {
  final h = name.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0xFFFFFF) % 360;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, h.toDouble(), 0.45, 0.27).toColor(),
      HSLColor.fromAHSL(1, ((h + 40) % 360).toDouble(), 0.50, 0.13).toColor(),
    ],
  );
}

String _initials(String name) {
  final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// Large focusable channel card (16:9 tile + name).
class ChannelCard extends StatefulWidget {
  const ChannelCard({
    super.key,
    required this.channel,
    required this.onOpen,
    this.autofocus = false,
  });
  final Channel channel;
  final VoidCallback onOpen;
  final bool autofocus;

  @override
  State<ChannelCard> createState() => _ChannelCardState();
}

class _ChannelCardState extends State<ChannelCard> {
  bool _focused = false;
  late final OkDetector _ok = OkDetector(onShort: () => widget.onOpen(), onLong: _toggleFav);

  @override
  void dispose() {
    _ok.dispose();
    super.dispose();
  }

  void _toggleFav() {
    if (!mounted) return;
    final added = AppScope.of(context).user.toggleFav(widget.channel.id);
    toast(context, added ? 'Added to Favourites' : 'Removed from Favourites');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.channel;
    final fav = AppScope.of(context).user.isFav(c.id);
    final noAudio = AppScope.of(context).user.isBad(c.id);
    return Focus(
      autofocus: widget.autofocus,
      onKeyEvent: (node, e) {
        final r = _ok.handle(e);
        if (r == KeyEventResult.handled) return r;
        if (e is KeyDownEvent && isFavKey(e.logicalKey)) {
          _toggleFav();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      onFocusChange: (f) {
        if (mounted) setState(() => _focused = f);
        if (f) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.5,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          );
        }
      },
      child: GestureDetector(
        onTap: widget.onOpen,
        onLongPress: _toggleFav,
        child: AnimatedScale(
          scale: _focused ? 1.07 : 1.0,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: Opacity(
            opacity: noAudio ? 0.5 : 1.0,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    gradient: _gradientFor(c.name),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _focused ? kAccent : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: _focused
                        ? [BoxShadow(color: kAccent.withAlpha(110), blurRadius: 26)]
                        : null,
                  ),
                  child: Stack(
                    children: [
                      if (c.logo != null)
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Image.network(
                              c.logo!,
                              fit: BoxFit.contain,
                              cacheWidth: 320,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          ),
                        )
                      else
                        Center(
                          child: Text(
                            _initials(c.name),
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            titleCase(c.language),
                            style: const TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ),
                      ),
                      if (noAudio)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB3261E),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'No audio',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      if (fav)
                        const Positioned(
                          right: 8,
                          top: 8,
                          child: Icon(Icons.favorite, color: kAccent, size: 22),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: _focused ? FontWeight.w700 : FontWeight.w500,
                  color: _focused ? Colors.white : Colors.white70,
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

/// Focusable pill (nav tabs, filter chips, on-screen keys).
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = false,
    this.activateOnFocus = false,
    this.compact = false,
    this.autofocus = false,
  });
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool selected;
  final bool activateOnFocus;
  final bool compact;
  final bool autofocus;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final fg = _focused ? Colors.black : (widget.selected ? Colors.white : Colors.white70);
    return Focus(
      autofocus: widget.autofocus,
      onFocusChange: (f) {
        if (mounted) setState(() => _focused = f);
        if (f && widget.activateOnFocus) widget.onPressed();
      },
      onKeyEvent: (node, e) {
        if (e is KeyDownEvent && OkDetector.isOk(e.logicalKey)) {
          widget.onPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 14 : 22,
            vertical: widget.compact ? 9 : 12,
          ),
          decoration: BoxDecoration(
            color: _focused
                ? kAccent
                : (widget.selected ? Colors.white12 : Colors.transparent),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: widget.compact ? 18 : 22, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: widget.compact ? 16 : 19,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One horizontal row of channels, lazily built.
class SectionRow extends StatelessWidget {
  const SectionRow({
    super.key,
    required this.title,
    required this.channels,
    required this.onOpen,
    this.autofocusFirst = false,
  });
  final String title;
  final List<Channel> channels;
  final void Function(int index) onOpen;
  final bool autofocusFirst;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 6),
          child: Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          height: 216,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            cacheExtent: 600,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
            itemCount: channels.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(right: 18),
              child: SizedBox(
                width: 260,
                child: ChannelCard(
                  key: ValueKey('$title/${channels[i].id}'),
                  channel: channels[i],
                  autofocus: autofocusFirst && i == 0,
                  onOpen: () => onOpen(i),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lazily built grid of channels.
class ChannelGrid extends StatelessWidget {
  const ChannelGrid({
    super.key,
    required this.channels,
    required this.onOpen,
    this.emptyText = '',
  });
  final List<Channel> channels;
  final void Function(int index) onOpen;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (channels.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, color: Colors.white54, height: 1.5),
        ),
      );
    }
    return GridView.builder(
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 40),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 290,
        mainAxisExtent: 200,
        mainAxisSpacing: 14,
        crossAxisSpacing: 18,
      ),
      itemCount: channels.length,
      itemBuilder: (context, i) => ChannelCard(
        key: ValueKey(channels[i].id),
        channel: channels[i],
        onOpen: () => onOpen(i),
      ),
    );
  }
}
