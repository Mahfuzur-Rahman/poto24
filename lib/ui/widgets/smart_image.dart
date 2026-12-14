import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'brand_logo.dart';

/// Pixel-perfect network image.
///
/// Measures its own slot, multiplies by the device pixel ratio, then:
///  * downloads the closest WordPress rendition (no blurry upscales,
///    no wasted megapixels), and
///  * decodes the bitmap at exactly the slot size (`memCacheWidth`), which
///    keeps memory low and scrolling smooth.
class SmartImage extends StatelessWidget {
  const SmartImage({
    super.key,
    required this.image,
    this.aspect,
    this.borderRadius = BorderRadius.zero,
    this.fit = BoxFit.cover,
  });

  final FeaturedImage? image;

  /// If set, the widget sizes itself to this aspect ratio.
  final double? aspect;
  final BorderRadius borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final child = LayoutBuilder(
      builder: (context, c) {
        final img = image;
        if (img == null) return const _ImagePlaceholder(showLogo: true);
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final w = c.maxWidth.isFinite ? c.maxWidth : 400.0;
        final h = c.maxHeight.isFinite ? c.maxHeight : w / 1.5;
        final variant = img.pick(w * dpr, aspect: w / h);
        // Decode at slot size (cover-fit needs the larger of the two scales).
        final scale = (w / variant.width) > (h / variant.height)
            ? w / variant.width
            : h / variant.height;
        final decodeW = (variant.width * scale * dpr).round().clamp(
          1,
          variant.width,
        );
        // Taller than the slot (e.g. an 800x1000 portrait in a 3:2 card):
        // crop from near the top so heads and faces stay in frame.
        final tallerThanSlot = variant.aspect < (w / h) * 0.95;
        return CachedNetworkImage(
          imageUrl: variant.url,
          fit: fit,
          alignment: tallerThanSlot
              ? const Alignment(0, -0.6)
              : Alignment.center,
          width: w,
          height: h,
          memCacheWidth: decodeW,
          filterQuality: FilterQuality.medium,
          fadeInDuration: const Duration(milliseconds: 180),
          fadeOutDuration: Duration.zero,
          placeholder: (_, _) => const _ImagePlaceholder(),
          errorWidget: (_, _, _) => const _ImagePlaceholder(showLogo: true),
        );
      },
    );

    Widget result = ClipRRect(borderRadius: borderRadius, child: child);
    if (aspect != null) {
      result = AspectRatio(aspectRatio: aspect!, child: result);
    }
    return Semantics(
      image: true,
      label: image?.alt.isNotEmpty == true ? image!.alt : null,
      child: result,
    );
  }
}

/// Image inside article HTML: chooses from `srcset` by width.
class ContentImage extends StatelessWidget {
  const ContentImage({super.key, required this.src, this.srcset, this.ratio});

  final String src;
  final String? srcset;
  final double? ratio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final target = c.maxWidth * dpr;
        var url = src;
        if (srcset != null && srcset!.isNotEmpty) {
          String? best;
          int bestW = 0;
          for (final part in srcset!.split(',')) {
            final bits = part.trim().split(RegExp(r'\s+'));
            if (bits.length < 2) continue;
            final w = int.tryParse(bits[1].replaceAll('w', '')) ?? 0;
            final better =
                best == null ||
                (bestW < target && w > bestW) ||
                (w >= target && w < bestW);
            if (better) {
              best = bits[0];
              bestW = w;
            }
          }
          if (best != null) url = best;
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: url,
            width: c.maxWidth,
            fit: BoxFit.fitWidth,
            memCacheWidth: target.round(),
            fadeInDuration: const Duration(milliseconds: 180),
            placeholder: (_, _) => AspectRatio(
              aspectRatio: ratio ?? 1.6,
              child: const _ImagePlaceholder(),
            ),
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.showLogo = false});

  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ColoredBox(
      color: cs.surfaceContainerHigh,
      child: showLogo
          ? LayoutBuilder(
              // Faded full wordmark, sized to the slot (thumbnails to heroes).
              builder: (context, c) => Center(
                child: Opacity(
                  opacity: 0.18,
                  child: BrandLogo(
                    height: (c.maxWidth * 0.55 / 3.4).clamp(10.0, 64.0),
                  ),
                ),
              ),
            )
          : const SizedBox.expand(),
    );
  }
}
