import '../core/config.dart';
import '../core/html_text.dart';

/// One rendition of an image (a WordPress media size).
class ImageVariant {
  final String url;
  final int width;
  final int height;

  const ImageVariant(this.url, this.width, this.height);

  double get aspect => height == 0 ? 1.5 : width / height;

  Map<String, dynamic> toJson() => {'u': url, 'w': width, 'h': height};

  factory ImageVariant.fromJson(Map<String, dynamic> j) =>
      ImageVariant(j['u'] as String, j['w'] as int, j['h'] as int);
}

/// Featured image with all available sizes, sorted by width ascending.
class FeaturedImage {
  final List<ImageVariant> variants;
  final String alt;

  const FeaturedImage(this.variants, this.alt);

  /// Picks the smallest rendition that still covers [targetPx] physical
  /// pixels wide, preferring a shape close to [aspect]. Keeps images sharp
  /// without downloading/decoding more pixels than the screen can show.
  ImageVariant pick(double targetPx, {double aspect = 1.5}) {
    ImageVariant? best;
    double bestScore = double.infinity;
    final maxW = variants.last.width;
    for (final v in variants) {
      // Too small renditions are heavily penalised (blurry).
      final covers = v.width >= targetPx || v.width == maxW;
      final sizePenalty = covers
          ? (v.width - targetPx).abs() / targetPx
          : 4 + (targetPx - v.width) / targetPx * 4;
      final shapePenalty = (v.aspect - aspect).abs() * 0.8;
      final score = sizePenalty + shapePenalty;
      if (score < bestScore) {
        bestScore = score;
        best = v;
      }
    }
    return best ?? variants.last;
  }

  Map<String, dynamic> toJson() => {
    'v': variants.map((e) => e.toJson()).toList(),
    'a': alt,
  };

  factory FeaturedImage.fromJson(Map<String, dynamic> j) => FeaturedImage(
    (j['v'] as List)
        .map((e) => ImageVariant.fromJson(e as Map<String, dynamic>))
        .toList(),
    j['a'] as String? ?? '',
  );

  /// Parses the `_embedded['wp:featuredmedia'][0]` object.
  static FeaturedImage? fromWpMedia(Map<String, dynamic>? media) {
    if (media == null) return null;
    final details = media['media_details'];
    final list = <ImageVariant>[];
    final seen = <String>{};
    if (details is Map && details['sizes'] is Map) {
      (details['sizes'] as Map).forEach((_, s) {
        if (s is! Map) return;
        final url = s['source_url'] as String?;
        final w = (s['width'] as num?)?.toInt() ?? 0;
        final h = (s['height'] as num?)?.toInt() ?? 0;
        if (url == null || w == 0 || !seen.add(url)) return;
        list.add(ImageVariant(url, w, h));
      });
    }
    final src = media['source_url'] as String?;
    if (list.isEmpty && src != null) {
      final w =
          (details is Map ? details['width'] as num? : null)?.toInt() ?? 1200;
      final h =
          (details is Map ? details['height'] as num? : null)?.toInt() ?? 800;
      list.add(ImageVariant(src, w, h));
    }
    if (list.isEmpty) return null;
    list.sort((a, b) => a.width.compareTo(b.width));
    return FeaturedImage(
      list,
      HtmlText.plain(media['alt_text'] as String? ?? ''),
    );
  }
}

class Post {
  final int id;
  final DateTime date; // UTC
  final String link;
  final String title;
  final String excerpt;
  final String contentHtml;
  final List<int> categories;
  final FeaturedImage? image;

  /// Computed once when parsed (in the parse isolate), not on every build.
  final int readingMinutes;

  /// WordPress author id (0 if unknown).
  final int authorId;

  /// Byline exactly as the website shows it, or null when unknown.
  final String? authorName;

  /// The name to print in the byline.
  String get byline =>
      (authorName != null && authorName!.trim().isNotEmpty)
      ? authorName!.trim()
      : AppConfig.fallbackByline;

  const Post({
    required this.id,
    required this.date,
    required this.link,
    required this.title,
    required this.excerpt,
    required this.contentHtml,
    required this.categories,
    required this.image,
    required this.readingMinutes,
    this.authorId = 0,
    this.authorName,
  });

  /// `author_name` (a public REST field, once the site plugin adds it) wins;
  /// otherwise the known display name for the author id.
  static String? _authorName(Map<String, dynamic> j, int id) {
    final fromApi = j['author_name'];
    if (fromApi is String && fromApi.trim().isNotEmpty) {
      return HtmlText.plain(fromApi);
    }
    return AppConfig.authorNames[id];
  }

  factory Post.fromWp(Map<String, dynamic> j) {
    final embedded = j['_embedded'] as Map<String, dynamic>?;
    final mediaList = embedded?['wp:featuredmedia'] as List?;
    final media =
        (mediaList != null && mediaList.isNotEmpty && mediaList.first is Map)
        ? mediaList.first as Map<String, dynamic>
        : null;
    final gmt = j['date_gmt'] as String?;
    final date = gmt != null
        ? DateTime.parse('${gmt}Z')
        : DateTime.parse(j['date'] as String).toUtc();
    final content = (j['content']?['rendered'] as String?) ?? '';
    final authorId = (j['author'] as num?)?.toInt() ?? 0;
    return Post(
      id: j['id'] as int,
      date: date,
      link: j['link'] as String? ?? '',
      title: HtmlText.plain((j['title']?['rendered'] as String?) ?? ''),
      excerpt: HtmlText.excerpt((j['excerpt']?['rendered'] as String?) ?? ''),
      contentHtml: content,
      categories: ((j['categories'] as List?) ?? const []).cast<int>(),
      image: FeaturedImage.fromWpMedia(media),
      readingMinutes: HtmlText.readingMinutes(content),
      authorId: authorId,
      authorName: _authorName(j, authorId),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'd': date.toIso8601String(),
    'l': link,
    't': title,
    'e': excerpt,
    'c': contentHtml,
    'cat': categories,
    'img': image?.toJson(),
    'rm': readingMinutes,
    'a': authorId,
    if (authorName != null) 'an': authorName,
  };

  factory Post.fromJson(Map<String, dynamic> j) {
    final content = j['c'] as String;
    return Post(
      id: j['id'] as int,
      date: DateTime.parse(j['d'] as String),
      link: j['l'] as String,
      title: j['t'] as String,
      excerpt: j['e'] as String,
      contentHtml: content,
      categories: (j['cat'] as List).cast<int>(),
      image: j['img'] == null
          ? null
          : FeaturedImage.fromJson(j['img'] as Map<String, dynamic>),
      // Older cached JSON has no 'rm': compute it once here.
      readingMinutes:
          (j['rm'] as num?)?.toInt() ?? HtmlText.readingMinutes(content),
      authorId: (j['a'] as num?)?.toInt() ?? 0,
      // Older cache / saved articles have no 'an': resolve from the id.
      authorName:
          j['an'] as String? ??
          AppConfig.authorNames[(j['a'] as num?)?.toInt() ?? 0],
    );
  }
}

class PostPage {
  final List<Post> posts;
  final int totalPages;

  /// [posts] already encoded for the on-disk cache (built off the UI thread).
  final String? cacheJson;

  const PostPage(this.posts, this.totalPages, {this.cacheJson});
}
