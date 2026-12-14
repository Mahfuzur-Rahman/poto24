import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../widgets/post_cards.dart';
import '../widgets/states.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  /// The filter box only appears once the list is long enough to need it.
  static const _filterFrom = 6;

  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _snack(String text, VoidCallback undo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(text),
          action: SnackBarAction(label: 'Undo', onPressed: undo),
        ),
      );
  }

  Future<void> _clearAll() async {
    final b = Bookmarks.instance;
    final n = b.items.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all saved stories?'),
        content: Text(
          n == 1
              ? 'This removes 1 story from Saved.'
              : 'This removes all $n stories from Saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final removed = b.clearAll();
    _filter.clear();
    _snack('Cleared ${removed.length} saved', () {
      for (var i = 0; i < removed.length; i++) {
        b.restore(removed[i], i);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = Bookmarks.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([b, _filter]),
      builder: (context, _) {
        final all = b.items;
        final showFilter = all.length >= _filterFrom;
        final q = showFilter ? _filter.text.trim().toLowerCase() : '';
        final List<Post> shown = q.isEmpty
            ? all
            : all
                  .where(
                    (p) =>
                        p.title.toLowerCase().contains(q) ||
                        p.excerpt.toLowerCase().contains(q),
                  )
                  .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Saved'),
            actions: [
              if (all.isNotEmpty)
                TextButton(
                  onPressed: _clearAll,
                  child: const Text('Clear all'),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: all.isEmpty
              ? const MessageState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'Nothing saved yet',
                  message:
                      'Tap the bookmark on any story to read it later — even offline.',
                )
              : CustomScrollView(
                  slivers: [
                    if (showFilter)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          child: TextField(
                            controller: _filter,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Filter ${all.length} saved stories',
                              prefixIcon: const Icon(Icons.filter_list_rounded),
                              suffixIcon: _filter.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear filter',
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: _filter.clear,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    if (shown.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: MessageState(
                          icon: Icons.search_off_rounded,
                          title: 'No saved stories match',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 24),
                        sliver: SliverList.separated(
                          itemCount: shown.length,
                          separatorBuilder: (_, _) =>
                              const Divider(indent: 16, endIndent: 16),
                          itemBuilder: (context, i) {
                            final p = shown[i];
                            return Dismissible(
                              key: ValueKey(p.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                color: Brand.red,
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (_) {
                                final index = b.items.indexOf(p);
                                b.toggle(p);
                                _snack(
                                  'Removed from saved',
                                  () => b.restore(p, index),
                                );
                              },
                              child: CompactCard(post: p, heroScope: 'saved'),
                            );
                          },
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
