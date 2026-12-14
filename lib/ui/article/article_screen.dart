import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/time_ago.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/news_repository.dart';
import '../home/sections_screen.dart';
import '../widgets/brand_logo.dart';
import '../widgets/post_cards.dart';
import '../widgets/smart_image.dart';
import '../widgets/states.dart';
import 'links.dart';

class ArticleScreen extends StatefulWidget {
  const ArticleScreen({super.key, required this.post, this.heroTag});

  final Post post;
  final String? heroTag;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  final _scroll = ScrollController();

  /// True while the hero photo is behind the status bar: icons go white.
  final _overPhoto = ValueNotifier<bool>(true);
  double _collapseAt = 0;

  /// Headline has scrolled away: show it in the pinned bar.
  final _showTitle = ValueNotifier<bool>(false);
  double _titleAt = 0;

  /// 0…1 reading progress through the whole page.
  final _progress = ValueNotifier<double>(0);

  Post get post => widget.post;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scroll.offset;
    _overPhoto.value = offset < _collapseAt;
    _showTitle.value = offset > _titleAt;
    final max = _scroll.position.maxScrollExtent;
    _progress.value = max <= 0 ? 0 : (offset / max).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _overPhoto.dispose();
    _showTitle.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _share() {
    // iPad shows the share sheet as a popover and needs an anchor rect,
    // otherwise share_plus throws. Anchor it to this screen.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    return SharePlus.instance.share(
      ShareParams(
        text: '${post.title}\n${post.link}',
        subject: post.title,
        sharePositionOrigin: origin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final imageHeight = (size.width * 0.66).clamp(220.0, 480.0);
    final hasImage = post.image != null;
    // Past this scroll offset the app bar shows its plain surface colour.
    _collapseAt = imageHeight - kToolbarHeight - topInset;
    // Roughly where the headline below the photo leaves the screen.
    _titleAt = (hasImage ? _collapseAt : 0) + 110;
    // Tablets / wide windows: keep lines at a readable length (~720px).
    final side = math.max(20.0, (size.width - 720) / 2);
    final extra = side - 20; // for blocks that already pad by 20
    final themeOverlay = Theme.of(context).appBarTheme.systemOverlayStyle;
    final photoOverlay = SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    );

    return Scaffold(
      body: ListenableBuilder(
        listenable: Settings.instance,
        builder: (context, _) {
          final scale = Settings.instance.textScale;
          return CustomScrollView(
            controller: _scroll,
            slivers: [
              ValueListenableBuilder<bool>(
                valueListenable: _overPhoto,
                builder: (context, overPhoto, _) => SliverAppBar(
                  pinned: true,
                  stretch: true,
                  systemOverlayStyle: hasImage && overPhoto
                      ? photoOverlay
                      : themeOverlay,
                  expandedHeight: hasImage ? imageHeight : null,
                  backgroundColor: cs.surface,
                  leading: const _CircleButton(child: BackButton()),
                  titleSpacing: 4,
                  title: ValueListenableBuilder<bool>(
                    valueListenable: _showTitle,
                    builder: (context, show, _) => AnimatedOpacity(
                      opacity: show ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(2),
                    child: ValueListenableBuilder<double>(
                      valueListenable: _progress,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 2,
                        color: Brand.red,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  ),
                  actions: [
                    _CircleButton(
                      child: IconButton(
                        tooltip: 'Text size',
                        icon: const Icon(Icons.text_fields_rounded),
                        onPressed: () => _showTextSize(context),
                      ),
                    ),
                    _CircleButton(child: _BookmarkButton(post: post)),
                    _CircleButton(
                      child: IconButton(
                        tooltip: 'Share',
                        icon: const Icon(Icons.ios_share_rounded),
                        onPressed: _share,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  flexibleSpace: !hasImage
                      ? null
                      : FlexibleSpaceBar(
                          stretchModes: const [StretchMode.zoomBackground],
                          background: Stack(
                            fit: StackFit.expand,
                            children: [
                              widget.heroTag == null
                                  ? SmartImage(image: post.image)
                                  : Hero(
                                      tag: widget.heroTag!,
                                      child: SmartImage(image: post.image),
                                    ),
                              // Top scrim: keeps the status bar and buttons
                              // readable over bright photos.
                              Align(
                                alignment: Alignment.topCenter,
                                child: IgnorePointer(
                                  child: Container(
                                    height: topInset + kToolbarHeight + 24,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0x8C000000),
                                          Color(0x00000000),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 22, side, 0),
                sliver: SliverList.list(
                  children: [
                    _SectionKicker(post: post),
                    const SizedBox(height: 10),
                    Text(
                      post.title,
                      style: t.headlineMedium?.copyWith(
                        fontSize:
                            (t.headlineMedium?.fontSize ?? 28) *
                            scale.clamp(0.9, 1.2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Byline(post: post),
                    const SizedBox(height: 18),
                    const Divider(),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: side),
                sliver: _ArticleBody(
                  html: post.contentHtml,
                  baseUrl: post.link,
                  scale: scale,
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: extra),
                sliver: SliverToBoxAdapter(
                  child: _ArticleFooter(post: post, onShare: _share),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: extra),
                sliver: SliverToBoxAdapter(child: _Related(post: post)),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + 24,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showTextSize(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const TextSizeSheet(),
    );
  }
}

/// Section label above the headline; taps through to that section.
class _SectionKicker extends StatelessWidget {
  const _SectionKicker({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // The category tree may arrive after the article opens.
      listenable: Services.categories,
      builder: (context, _) {
        final section = Services.categories.sectionFor(post);
        if (section == null) return Kicker(post);
        return Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SectionScreen(section: section),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Kicker(post)),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Brand.red,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Translucent circle behind app-bar icons so they read over photos.
class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface.withValues(alpha: 0.82),
          shape: BoxShape.circle,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: cs.onSurface, size: 22),
          child: child,
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final b = Bookmarks.instance;
    return ListenableBuilder(
      listenable: b,
      builder: (context, _) {
        final saved = b.contains(post.id);
        return IconButton(
          tooltip: saved ? 'Remove from saved' : 'Save',
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              key: ValueKey(saved),
              color: saved ? Brand.red : null,
            ),
          ),
          onPressed: () {
            final now = b.toggle(post);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                  content: Text(
                    now ? 'Saved for offline reading' : 'Removed from saved',
                  ),
                ),
              );
          },
        );
      },
    );
  }
}

class _Byline extends StatelessWidget {
  const _Byline({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final muted = cs.onSurface.withValues(alpha: 0.6);
    return Row(
      children: [
        const BrandLogo(height: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.byline,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '${longDate(post.date.toLocal())}  ·  ${post.readingMinutes} min read',
                style: t.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Renders the WordPress HTML as a lazily-built sliver list:
/// long articles stay smooth because off-screen blocks aren't built.
class _ArticleBody extends StatelessWidget {
  const _ArticleBody({
    required this.html,
    required this.baseUrl,
    required this.scale,
  });

  final String html;
  final String baseUrl;
  final double scale;

  static final _ytId = RegExp(
    r'(?:youtube\.com/(?:watch\?v=|embed/|shorts/)|youtu\.be/)([A-Za-z0-9_-]{11})',
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final body = t.bodyLarge!.copyWith(
      fontSize: 17.5 * scale,
      height: 1.65,
      color: cs.onSurface.withValues(alpha: 0.92),
    );
    final link = cs.primary.toARGB32() & 0xFFFFFF;
    final linkHex = '#${link.toRadixString(16).padLeft(6, '0')}';

    return HtmlWidget(
      html,
      renderMode: RenderMode.sliverList,
      textStyle: body,
      onTapUrl: (url) => openArticleLink(context, url, base: baseUrl),
      customStylesBuilder: (e) {
        switch (e.localName) {
          case 'p':
            return {'margin': '0 0 1.05em 0'};
          case 'h2':
            return {
              'font-size': '1.35em',
              'margin': '1.2em 0 0.5em 0',
              'line-height': '1.3',
            };
          case 'h3':
          case 'h4':
            return {
              'font-size': '1.18em',
              'margin': '1.1em 0 0.4em 0',
              'line-height': '1.3',
            };
          case 'a':
            return {
              'color': linkHex,
              'text-decoration': 'none',
              'font-weight': '600',
            };
          case 'blockquote':
            return {
              'border-left': '3px solid #E4252B',
              'padding-left': '14px',
              'margin': '1em 0',
              'font-style': 'italic',
            };
          case 'figcaption':
            return {
              'font-size': '0.8em',
              'opacity': '0.65',
              'margin-top': '6px',
            };
          case 'figure':
            return {'margin': '1em 0'};
          case 'li':
            return {'margin-bottom': '0.4em'};
        }
        return null;
      },
      customWidgetBuilder: (e) {
        final name = e.localName;
        if (name == 'img') {
          final src = e.attributes['src'] ?? e.attributes['data-src'];
          if (src == null || src.isEmpty) return const SizedBox.shrink();
          final w = double.tryParse(e.attributes['width'] ?? '');
          final h = double.tryParse(e.attributes['height'] ?? '');
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ContentImage(
              src: src,
              srcset: e.attributes['srcset'],
              ratio: (w != null && h != null && h > 0) ? w / h : null,
            ),
          );
        }
        if (name == 'iframe' ||
            (name == 'figure' && e.classes.contains('wp-block-embed'))) {
          final src = e.attributes['src'] ?? e.text.trim();
          final match = _ytId.firstMatch(src);
          if (match != null) return _VideoCard(videoId: match.group(1)!);
          if (src.startsWith('http')) return _LinkCard(url: src);
          return const SizedBox.shrink();
        }
        if (name == 'script' || name == 'style') return const SizedBox.shrink();
        return null;
      },
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.videoId});

  final String videoId;

  @override
  Widget build(BuildContext context) {
    final url = 'https://www.youtube.com/watch?v=$videoId';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Material(
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openExternal(context, url),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ContentImage(
                  src: 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
                  ratio: 16 / 9,
                ),
                const ColoredBox(color: Color(0x33000000)),
                Center(
                  child: Container(
                    width: 68,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Brand.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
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

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(url)?.host ?? url;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: OutlinedButton.icon(
        onPressed: () => openExternal(context, url),
        icon: const Icon(Icons.open_in_new_rounded, size: 18),
        label: Text(
          'Open embedded content · $host',
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _ArticleFooter extends StatelessWidget {
  const _ArticleFooter({required this.post, required this.onShare});

  final Post post;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Brand.navy,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onShare,
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: const Text('Share story'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => openExternal(context, post.link),
              icon: const Icon(Icons.public_rounded, size: 18),
              label: const Text('Open on web'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "More from <section>" — 4 related stories from the same category.
class _Related extends StatefulWidget {
  const _Related({required this.post});

  final Post post;

  @override
  State<_Related> createState() => _RelatedState();
}

class _RelatedState extends State<_Related> {
  late final Future<List<Post>> _future = _load();
  int? _category;

  Future<List<Post>> _load() async {
    final cats = widget.post.categories;
    for (final c in cats) {
      if (!AppConfig.hiddenCategoryIds.contains(c)) {
        _category = c;
        break;
      }
    }
    if (_category == null) return const [];
    final page = await Services.api.posts(
      category: _category,
      perPage: 4,
      exclude: [widget.post.id],
    );
    return page.posts;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Post>>(
      future: _future,
      builder: (context, snap) {
        final items = snap.data;
        if (items == null || items.isEmpty) return const SizedBox(height: 8);
        final name = Services.categories.nameFor(widget.post) ?? 'Potomac24';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            const Divider(thickness: 6),
            SectionHeader('More from $name'),
            for (final p in items) ...[
              CompactCard(post: p, heroScope: 'rel${widget.post.id}'),
              if (p != items.last) const Divider(indent: 16, endIndent: 16),
            ],
          ],
        );
      },
    );
  }
}

/// Article text-size slider with a live preview line. No heading or outer
/// padding, so it fits both the bottom sheet and the Settings page.
class TextSizeControl extends StatelessWidget {
  const TextSizeControl({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('A', style: TextStyle(fontSize: 14)),
              Expanded(
                child: Slider(
                  value: s.textScale,
                  min: Settings.minScale,
                  max: Settings.maxScale,
                  divisions: 6,
                  label: '${(s.textScale * 100).round()}%',
                  onChanged: s.setTextScale,
                ),
              ),
              const Text('A', style: TextStyle(fontSize: 24)),
            ],
          ),
          Text(
            'The quick brown fox reads Potomac24 every morning.',
            style: t.bodyLarge?.copyWith(fontSize: 17.5 * s.textScale),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet (from the article's "Aa" button) with the text-size slider.
class TextSizeSheet extends StatelessWidget {
  const TextSizeSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Text size', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const TextSizeControl(),
        ],
      ),
    );
  }
}
