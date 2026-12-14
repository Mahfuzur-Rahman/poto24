import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../core/config.dart';
import '../../core/text_metrics.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/news_repository.dart';
import '../settings/settings_screen.dart';
import '../widgets/brand_logo.dart';
import '../widgets/feed_list.dart';
import '../widgets/post_cards.dart';
import '../widgets/states.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: kSections.length + 1,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 60,
          title: const BrandLogo(height: 34),
          actions: [
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
            const SizedBox(width: 4),
          ],
          bottom: TabBar(
            isScrollable: true,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            labelPadding: const EdgeInsets.symmetric(horizontal: 10),
            tabs: [
              const Tab(text: 'Top Stories', height: 44),
              for (final s in kSections) Tab(text: s.name, height: 44),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const _TopStories(),
            for (final s in kSections)
              FeedList(
                controller: Services.feed(category: s.id),
                heroScope: 'sec${s.id}',
              ),
          ],
        ),
      ),
    );
  }
}

/// "Top Stories": lead carousel, editor's picks strip, latest news.
class _TopStories extends StatefulWidget {
  const _TopStories();

  @override
  State<_TopStories> createState() => _TopStoriesState();
}

class _TopStoriesState extends State<_TopStories> {
  final lead = Services.feed(
    category: AppConfig.leadCategoryId,
    perPage: 5,
    paginated: false,
  );
  final picks = Services.feed(
    category: AppConfig.editorsPickCategoryId,
    perPage: 10,
    paginated: false,
  );
  final latest = Services.feed();

  @override
  void initState() {
    super.initState();
    lead.ensureStarted();
    picks.ensureStarted();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: lead,
      builder: (context, _) => FeedList(
        controller: latest,
        heroScope: 'latest',
        leadFirst: false,
        listTitle: 'Latest News',
        skipIds: lead.items.map((p) => p.id).toSet(),
        onRefreshExtra: () => Future.wait([lead.refresh(), picks.refresh()]),
        headerSlivers: [
          SliverToBoxAdapter(child: _LeadCarousel(controller: lead)),
          SliverToBoxAdapter(child: _PicksStrip(controller: picks)),
        ],
      ),
    );
  }
}

class _LeadCarousel extends StatefulWidget {
  const _LeadCarousel({required this.controller});

  final FeedController controller;

  @override
  State<_LeadCarousel> createState() => _LeadCarouselState();
}

class _LeadCarouselState extends State<_LeadCarousel> {
  final _page = PageController(viewportFraction: 0.9);
  final _index = ValueNotifier<int>(0);

  @override
  void dispose() {
    _page.dispose();
    _index.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final height = (width * 0.9 * 1.08).clamp(280.0, 460.0);
    final c = widget.controller;
    final items = c.items;

    if (items.isEmpty) {
      // Failed or genuinely empty: collapse instead of shimmering forever.
      // Pull-to-refresh on the page retries the lead feed too.
      final loading =
          c.status == FeedStatus.loading || c.status == FeedStatus.idle;
      if (!loading) return const SizedBox(height: 4);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Skeleton(child: Bone(height: height, radius: 18)),
      );
    }

    return Column(
      children: [
        const SizedBox(height: 14),
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _page,
            itemCount: items.length,
            onPageChanged: (i) => _index.value = i,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: HeroCard(post: items[i], heroScope: 'lead'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: _index,
          builder: (context, idx, _) => _Dots(count: items.length, index: idx),
        ),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == index
                  ? Brand.red
                  : cs.onSurface.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _PicksStrip extends StatelessWidget {
  const _PicksStrip({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final List<Post> items = controller.items;
        final loading =
            controller.status == FeedStatus.loading ||
            controller.status == FeedStatus.idle;
        if (items.isEmpty && !loading) return const SizedBox(height: 8);
        // StripCard: 230-wide 3:2 image + 10 + kicker + 4 + 3-line title.
        // Grows with the system text size so large text doesn't overflow.
        final t = Theme.of(context).textTheme;
        final kicker = textLinesHeight(
          context,
          t.labelSmall?.copyWith(fontSize: 11),
          1,
        );
        final title = textLinesHeight(
          context,
          t.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
          3,
        );
        final height = math.max(262.0, 230 / 1.5 + 10 + kicker + 4 + title + 6);
        if (items.isEmpty) return _PicksSkeleton(height: height);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader("Editor's Picks"),
            SizedBox(
              height: height,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, i) =>
                    StripCard(post: items[i], heroScope: 'pick'),
              ),
            ),
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }
}

/// Editor's Picks placeholder while the strip loads on a cold start.
class _PicksSkeleton extends StatelessWidget {
  const _PicksSkeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader("Editor's Picks"),
        SizedBox(
          height: height,
          child: Skeleton(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, _) => const SizedBox(
                width: 230,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(aspectRatio: 3 / 2, child: Bone(radius: 12)),
                    SizedBox(height: 12),
                    Bone(width: 80, height: 9),
                    SizedBox(height: 8),
                    Bone(height: 14),
                    SizedBox(height: 6),
                    Bone(width: 150, height: 14),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}
