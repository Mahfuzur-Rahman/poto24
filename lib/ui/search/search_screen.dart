import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/news_repository.dart';
import '../widgets/feed_list.dart';
import '../widgets/states.dart';

const _suggestions = [
  'Funding',
  'Pitch competition',
  'AI',
  'Startup',
  'Grant',
  'Maryland',
  'Virginia',
  'Space',
  'Workshop',
  'University',
];

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  FeedController? _feed;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _focus.dispose();
    _feed?.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _run(v));
  }

  void _run(String v) {
    final q = v.trim();
    if (q == _query) return;
    if (q.length >= 2) Settings.instance.addRecentSearch(q);
    final old = _feed;
    setState(() {
      _query = q;
      _feed = q.length < 2
          ? null
          : (FeedController(cacheKey: 'search', search: q, persist: false)
              ..ensureStarted());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  void _pick(String s) {
    _debounce?.cancel();
    _text.text = s;
    _text.selection = TextSelection.collapsed(offset: s.length);
    _focus.unfocus();
    _run(s);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 16,
        title: TextField(
          controller: _text,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (v) {
            _debounce?.cancel();
            _run(v);
          },
          decoration: InputDecoration(
            hintText: 'Search Potomac24',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: ListenableBuilder(
              listenable: _text,
              builder: (context, _) => _text.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _text.clear();
                        _run('');
                      },
                    ),
            ),
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _feed == null
            ? ListView(
                key: const ValueKey('suggest'),
                padding: const EdgeInsets.all(16),
                children: [
                  // One character typed: say why nothing is happening.
                  ListenableBuilder(
                    listenable: _text,
                    builder: (context, _) => _text.text.trim().length == 1
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              'Type at least 2 characters to search.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  _RecentSearches(onPick: _pick),
                  Text(
                    'Popular topics',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _suggestions)
                        ActionChip(
                          avatar: Icon(
                            Icons.trending_up_rounded,
                            size: 16,
                            color: cs.primary,
                          ),
                          label: Text(s),
                          onPressed: () => _pick(s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  const MessageState(
                    icon: Icons.manage_search_rounded,
                    title: 'Find any story',
                    message:
                        'Search founders, companies, events, funding and more.',
                  ),
                ],
              )
            : FeedList(
                key: ValueKey(_query),
                controller: _feed!,
                heroScope: 'search',
                leadFirst: false,
              ),
      ),
    );
  }
}

/// "Recent searches" list above the popular topics (hidden when empty).
class _RecentSearches extends StatelessWidget {
  const _RecentSearches({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final settings = Settings.instance;
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final recent = settings.recentSearches;
        if (recent.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Recent searches', style: t.titleMedium)),
                TextButton(
                  onPressed: settings.clearRecentSearches,
                  child: const Text('Clear'),
                ),
              ],
            ),
            for (final q in recent)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.history_rounded),
                title: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => onPick(q),
                trailing: IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => settings.removeRecentSearch(q),
                ),
              ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}
