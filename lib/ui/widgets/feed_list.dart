import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../../core/time_ago.dart';
import '../../data/news_repository.dart';
import 'post_cards.dart';
import 'states.dart';

/// Infinite, pull-to-refresh list for one [FeedController].
///
/// First item is a large [LeadCard], the rest are [CompactCard]s.
/// Extra slivers can be placed above the list via [headerSlivers].
class FeedList extends StatefulWidget {
  const FeedList({
    super.key,
    required this.controller,
    required this.heroScope,
    this.headerSlivers = const [],
    this.onRefreshExtra,
    this.leadFirst = true,
    this.skipIds = const {},
    this.listTitle,
  });

  final FeedController controller;
  final String heroScope;
  final List<Widget> headerSlivers;
  final Future<void> Function()? onRefreshExtra;
  final bool leadFirst;
  final Set<int> skipIds;
  final String? listTitle;

  @override
  State<FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<FeedList>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.controller.ensureStarted();
  }

  Future<void> _refresh() async {
    final c = widget.controller;
    final results = await Future.wait<Object?>([
      c.refresh(),
      if (widget.onRefreshExtra != null) widget.onRefreshExtra!(),
    ]);
    final ok = results.first as bool;
    // With nothing on screen the full-page error state already explains it.
    if (ok || !mounted || c.items.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(c.error ?? "Couldn't refresh."),
          action: SnackBarAction(label: 'Retry', onPressed: _refresh),
        ),
      );
  }

  bool _onScroll(ScrollNotification n) {
    // Ignore horizontal carousels / strips nested inside the feed.
    if (n.depth != 0) return false;
    if (n.metrics.extentAfter < 900) widget.controller.loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.controller;
    return RefreshIndicator(
      onRefresh: _refresh,
      edgeOffset: 0,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        // The scroll view and header slivers (carousel, picks…) are built
        // once; only the feed's own slivers rebuild when the feed changes.
        child: CustomScrollView(
          key: PageStorageKey('feed-${widget.heroScope}'),
          physics: const AlwaysScrollableScrollPhysics(),
          scrollCacheExtent: const ScrollCacheExtent.pixels(800),
          slivers: [
            ...widget.headerSlivers,
            ListenableBuilder(
              listenable: c,
              builder: (context, _) {
                final posts = widget.skipIds.isEmpty
                    ? c.items
                    : c.items
                          .where((p) => !widget.skipIds.contains(p.id))
                          .toList();
                return SliverMainAxisGroup(
                  slivers: [
                    if (c.showingCache && c.error != null)
                      SliverToBoxAdapter(child: _OfflineBanner(controller: c)),
                    if (widget.listTitle != null && posts.isNotEmpty)
                      SliverToBoxAdapter(
                        child: SectionHeader(widget.listTitle!),
                      ),
                    if (c.status == FeedStatus.loading && posts.isEmpty)
                      SliverToBoxAdapter(
                        child: FeedSkeleton(withLead: widget.leadFirst),
                      )
                    else if (c.status == FeedStatus.error && posts.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: MessageState(
                          icon: Icons.wifi_off_rounded,
                          title: "Can't load stories",
                          message: c.error,
                          actionLabel: 'Try again',
                          onAction: c.refresh,
                        ),
                      )
                    else if (posts.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: MessageState(
                          icon: Icons.article_outlined,
                          title: 'No stories yet',
                        ),
                      )
                    else
                      SliverList.separated(
                        itemCount: posts.length,
                        separatorBuilder: (_, _) =>
                            const Divider(indent: 16, endIndent: 16),
                        itemBuilder: (context, i) {
                          final p = posts[i];
                          if (i == 0 && widget.leadFirst) {
                            return LeadCard(
                              post: p,
                              heroScope: widget.heroScope,
                            );
                          }
                          return CompactCard(
                            post: p,
                            heroScope: widget.heroScope,
                          );
                        },
                      ),
                    SliverToBoxAdapter(child: _Footer(controller: c)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.items.isEmpty) return const SizedBox(height: 24);
    if (controller.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }
    if (controller.loadMoreError) {
      final t = Theme.of(context).textTheme;
      return InkWell(
        onTap: controller.retryLoadMore,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.refresh_rounded, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  "Couldn't load more · Tap to retry",
                  style: t.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!controller.hasMore && !controller.showingCache) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
        child: Center(
          child: Text(
            "You're all caught up",
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    return const SizedBox(height: 80);
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = controller;
    final saved = c.cachedAt;
    final headline = c.offline ? "You're offline" : "Couldn't reach Potomac24";
    var ago = saved == null ? '' : timeAgo(saved);
    if (ago == 'Just now' || ago == 'Yesterday') ago = ago.toLowerCase();
    final age = saved == null ? 'showing saved stories' : 'updated $ago';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            c.offline ? Icons.cloud_off_rounded : Icons.sync_problem_rounded,
            size: 18,
            color: cs.onSurface.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text('$headline · $age', style: t.bodySmall)),
          TextButton(onPressed: c.refresh, child: const Text('Retry')),
        ],
      ),
    );
  }
}
