import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../core/config.dart';
import '../../core/text_metrics.dart';
import '../../core/theme.dart';
import '../../data/news_repository.dart';
import '../widgets/feed_list.dart';

const _sectionIcons = <int, IconData>{
  125: Icons.location_city_rounded,
  179: Icons.rocket_launch_rounded,
  129: Icons.event_available_rounded,
  133: Icons.school_rounded,
  175: Icons.business_center_rounded,
  130: Icons.memory_rounded,
  137: Icons.emoji_events_rounded,
  168: Icons.satellite_alt_rounded,
  156: Icons.payments_rounded,
  169: Icons.public_rounded,
  126: Icons.spa_rounded,
  128: Icons.edit_note_rounded,
  228: Icons.play_circle_rounded,
};

class SectionsScreen extends StatelessWidget {
  const SectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    // Tile: 14 padding + 42 icon + ≥8 gap + 2-line name + 4 + 2-line blurb
    // + 14 padding, measured at the user's text scale so tiles never overflow.
    final extent = math.max(
      148.0,
      14 +
          42 +
          8 +
          textLinesHeight(context, t.titleMedium, 2) +
          4 +
          textLinesHeight(context, t.bodySmall, 2) +
          14 +
          1,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Sections')),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 260,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: extent,
        ),
        itemCount: kSections.length,
        itemBuilder: (context, i) {
          final s = kSections[i];
          final dark = Theme.of(context).brightness == Brightness.dark;
          final accent = i.isEven
              ? (dark ? cs.primary : Brand.navy)
              : Brand.red;
          return Material(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SectionScreen(section: s)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _sectionIcons[s.id] ?? Icons.article_rounded,
                        color: accent,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 8),
                    Text(
                      s.name,
                      style: t.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.blurb,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.name)),
      body: FeedList(
        controller: Services.feed(category: section.id),
        heroScope: 'secpage${section.id}',
      ),
    );
  }
}
