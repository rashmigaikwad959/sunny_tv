import 'package:flutter/material.dart';
import 'app_scope.dart';
import 'models.dart';
import 'player_screen.dart';
import 'widgets.dart';

typedef OpenChannel = void Function(List<Channel> list, int index);

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  static const _labels = ['Home', 'Favourites', 'Categories', 'Languages', 'Search'];
  static const _icons = [
    Icons.home_rounded,
    Icons.favorite_rounded,
    Icons.grid_view_rounded,
    Icons.language_rounded,
    Icons.search_rounded,
  ];

  void _open(List<Channel> list, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(channels: list, index: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(48, 22, 48, 0),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.wb_sunny_rounded, color: kAccent, size: 34),
                const SizedBox(width: 10),
                const Text(
                  'SUNNY TV',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 3),
                ),
                const Spacer(),
                for (var i = 0; i < _labels.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: PillButton(
                      label: _labels[i],
                      icon: _icons[i],
                      selected: _tab == i,
                      activateOnFocus: true,
                      onPressed: () {
                        if (_tab != i) setState(() => _tab = i);
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([scope.catalog, scope.user]),
                builder: (context, _) => _body(scope),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppScope scope) {
    switch (_tab) {
      case 0:
        return HomeRows(onOpen: _open);
      case 1:
        final favs = _resolve(scope, scope.user.favIds);
        return ChannelGrid(
          channels: favs,
          onOpen: (i) => _open(favs, i),
          emptyText: 'No favourites yet.\nHold OK (or press F) on any channel to add it.',
        );
      case 2:
        return FilterGrid(
          key: const ValueKey('categories'),
          options: kCategories,
          matches: (c, o) => c.category == o,
          onOpen: _open,
        );
      case 3:
        return FilterGrid(
          key: const ValueKey('languages'),
          options: kLanguages,
          matches: (c, o) => c.language == o,
          onOpen: _open,
        );
      default:
        return SearchTab(onOpen: _open);
    }
  }
}

/// IDs -> channels, silently skipping IDs missing from the current catalog.
List<Channel> _resolve(AppScope scope, List<String> ids) =>
    ids.map((id) => scope.catalog.byId[id]).whereType<Channel>().toList();

class _Section {
  _Section(this.title, this.channels);
  final String title;
  final List<Channel> channels;
}

class HomeRows extends StatelessWidget {
  const HomeRows({super.key, required this.onOpen});
  final OpenChannel onOpen;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final all = scope.catalog.channels;
    final sections = <_Section>[
      _Section('Favourites', _resolve(scope, scope.user.favIds)),
      _Section('Recently Watched', _resolve(scope, scope.user.recentIds)),
      for (final cat in kCategories)
        _Section(titleCase(cat), all.where((c) => c.category == cat).toList()),
    ].where((s) => s.channels.isNotEmpty).toList();

    if (sections.isEmpty) {
      return const Center(
        child: Text('No channels loaded.', style: TextStyle(fontSize: 20, color: Colors.white54)),
      );
    }
    return ListView.builder(
      cacheExtent: 700,
      padding: const EdgeInsets.only(bottom: 40),
      itemCount: sections.length,
      itemBuilder: (context, i) {
        final s = sections[i];
        return SectionRow(
          key: ValueKey(s.title),
          title: s.title,
          channels: s.channels,
          autofocusFirst: i == 0,
          onOpen: (idx) => onOpen(s.channels, idx),
        );
      },
    );
  }
}

/// Chip row + grid. Used for both Categories and Languages.
class FilterGrid extends StatefulWidget {
  const FilterGrid({
    super.key,
    required this.options,
    required this.matches,
    required this.onOpen,
  });
  final List<String> options;
  final bool Function(Channel c, String option) matches;
  final OpenChannel onOpen;
  @override
  State<FilterGrid> createState() => _FilterGridState();
}

class _FilterGridState extends State<FilterGrid> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final list = scope.catalog.channels
        .where((c) => widget.matches(c, widget.options[_sel]))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              for (var i = 0; i < widget.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: PillButton(
                    label: titleCase(widget.options[i]),
                    selected: _sel == i,
                    activateOnFocus: true,
                    onPressed: () {
                      if (_sel != i) setState(() => _sel = i);
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ChannelGrid(
            channels: list,
            emptyText: 'No channels here yet.',
            onOpen: (i) => widget.onOpen(list, i),
          ),
        ),
      ],
    );
  }
}

/// Remote-friendly search: on-screen A-Z / 0-9 keys + live results.
class SearchTab extends StatefulWidget {
  const SearchTab({super.key, required this.onOpen});
  final OpenChannel onOpen;
  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  String _q = '';
  static final _keys = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'.split('');

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final needle = _q.trim().toLowerCase();
    final results = scope.catalog.channels
        .where((c) =>
            needle.isEmpty ||
            c.name.toLowerCase().contains(needle) ||
            c.language.contains(needle) ||
            c.category.contains(needle))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: Colors.white54),
              const SizedBox(width: 10),
              Text(
                _q.isEmpty ? 'Type to search channels' : _q,
                style: TextStyle(
                  fontSize: 24,
                  color: _q.isEmpty ? Colors.white38 : Colors.white,
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final k in _keys)
              PillButton(label: k, compact: true, onPressed: () => setState(() => _q += k)),
            PillButton(label: 'Space', compact: true, onPressed: () => setState(() => _q += ' ')),
            PillButton(
              label: 'Delete',
              compact: true,
              onPressed: () =>
                  setState(() => _q = _q.isEmpty ? _q : _q.substring(0, _q.length - 1)),
            ),
            PillButton(label: 'Clear', compact: true, onPressed: () => setState(() => _q = '')),
          ],
        ),
        Expanded(
          child: ChannelGrid(
            channels: results,
            emptyText: 'No matching channels.',
            onOpen: (i) => widget.onOpen(results, i),
          ),
        ),
      ],
    );
  }
}
