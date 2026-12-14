import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/time_ago.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/news_repository.dart';
import '../article/article_screen.dart';
import 'smart_image.dart';

void openArticle(BuildContext context, Post post, {String? heroTag}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ArticleScreen(post: post, heroTag: heroTag),
    ),
  );
}

/// Red uppercase section label ("ENTREPRENEURSHIP").
class Kicker extends StatelessWidget {
  const Kicker(this.post, {super.key, this.color});

  final Post post;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // Rebuilds when category names arrive from the API.
    return ListenableBuilder(
      listenable: Services.categories,
      builder: (context, _) {
        final name = Services.categories.nameFor(post);
        if (name == null) return const SizedBox.shrink();
        return Text(
          name.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color ?? Brand.red,
            fontSize: 11,
          ),
        );
      },
    );
  }
}

class MetaLine extends StatelessWidget {
  const MetaLine(this.post, {super.key, this.color, this.showReading = true});

  final Post post;
  final Color? color;
  final bool showReading;

  @override
  Widget build(BuildContext context) {
    final c =
        color ??
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
    final parts = [
      timeAgo(post.date.toLocal()),
      if (showReading) '${post.readingMinutes} min read',
    ];
    return Text(
      parts.join('  ·  '),
      maxLines: 1,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: c, height: 1.2),
    );
  }
}

/// Small bookmark toggle for feed cards; red when the story is saved.
class SaveButton extends StatelessWidget {
  const SaveButton(this.post, {super.key});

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
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 32),
          iconSize: 20,
          icon: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: saved
                ? Brand.red
                : Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.45),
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

/// Meta line with the save button at the end of the row.
class _MetaRow extends StatelessWidget {
  const _MetaRow(this.post);

  final Post post;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: MetaLine(post)),
      SaveButton(post),
    ],
  );
}

/// Big hero card with image + gradient + white headline (carousel).
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.post, required this.heroScope});

  final Post post;
  final String heroScope;

  @override
  Widget build(BuildContext context) {
    final tag = '$heroScope-${post.id}';
    final t = Theme.of(context).textTheme;
    return RepaintBoundary(
      child: Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openArticle(context, post, heroTag: tag),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: tag,
                child: SmartImage(image: post.image),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.35, 1],
                    colors: [Color(0x00000000), Color(0xE6000000)],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Brand.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Kicker(post, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      post.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: t.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 8),
                    MetaLine(post, color: Colors.white70),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-width card: image on top, headline + excerpt below.
class LeadCard extends StatelessWidget {
  const LeadCard({super.key, required this.post, required this.heroScope});

  final Post post;
  final String heroScope;

  @override
  Widget build(BuildContext context) {
    final tag = '$heroScope-${post.id}';
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: InkWell(
        onTap: () => openArticle(context, post, heroTag: tag),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: tag,
                child: SmartImage(
                  image: post.image,
                  aspect: 16 / 10,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(height: 14),
              Kicker(post),
              const SizedBox(height: 6),
              Text(post.title, style: t.headlineSmall),
              if (post.excerpt.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  post.excerpt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              _MetaRow(post),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact row: text left, square-ish thumbnail right.
class CompactCard extends StatelessWidget {
  const CompactCard({super.key, required this.post, required this.heroScope});

  final Post post;
  final String heroScope;

  @override
  Widget build(BuildContext context) {
    final tag = '$heroScope-${post.id}';
    final t = Theme.of(context).textTheme;
    return RepaintBoundary(
      child: InkWell(
        onTap: () => openArticle(context, post, heroTag: tag),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Kicker(post),
                    const SizedBox(height: 5),
                    Text(
                      post.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    _MetaRow(post),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Hero(
                tag: tag,
                child: SizedBox(
                  width: 108,
                  height: 84,
                  child: SmartImage(
                    image: post.image,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small vertical card for horizontal strips.
class StripCard extends StatelessWidget {
  const StripCard({super.key, required this.post, required this.heroScope});

  final Post post;
  final String heroScope;

  @override
  Widget build(BuildContext context) {
    final tag = '$heroScope-${post.id}';
    return RepaintBoundary(
      child: SizedBox(
        width: 230,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => openArticle(context, post, heroTag: tag),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: tag,
                child: SmartImage(
                  image: post.image,
                  aspect: 3 / 2,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 10),
              Kicker(post),
              const SizedBox(height: 4),
              Text(
                post.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
