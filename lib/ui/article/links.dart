import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../data/news_repository.dart';
import '../widgets/states.dart';
import 'article_screen.dart';

const _siteHosts = {'potomac24.com', 'www.potomac24.com'};

/// First path segments on potomac24.com that are never single posts.
const _nonPostPrefixes = {
  'category',
  'tag',
  'author',
  'page',
  'search',
  'feed',
  'comments',
  'wp-content',
  'wp-admin',
  'wp-json',
  'wp-includes',
  'wp-login.php',
};

/// Opens [url] in the external browser / app (mail, phone, YouTube, …).
/// Never throws; shows a SnackBar when the link can't be opened.
Future<bool> openExternal(BuildContext context, String url) async {
  final uri = Uri.tryParse(url.trim());
  var ok = false;
  if (uri != null && uri.hasScheme) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text("Couldn't open this link."),
        ),
      );
  }
  return ok;
}

/// The post slug if [uri] looks like a potomac24.com article, else null.
String? potomac24PostSlug(Uri uri) {
  if (uri.scheme != 'https' && uri.scheme != 'http') return null;
  if (!_siteHosts.contains(uri.host.toLowerCase())) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return null; // home page
  if (_nonPostPrefixes.contains(segments.first.toLowerCase())) return null;
  final slug = segments.last;
  if (slug.contains('.')) return null; // a file (pdf, jpg, …)
  return slug;
}

/// Handles a link tapped inside an article's HTML.
///
/// Relative links are resolved against [base] (the article's own URL),
/// same-page `#anchor` links are ignored, potomac24.com articles open in the
/// app, and everything else opens externally. Always returns true so the
/// HTML widget does not run its own handler.
Future<bool> openArticleLink(
  BuildContext context,
  String href, {
  required String base,
}) async {
  final parsedBase = Uri.tryParse(base);
  final baseUri = (parsedBase != null && parsedBase.hasScheme)
      ? parsedBase
      : null;
  var uri = Uri.tryParse(href.trim());
  if (uri == null) {
    return openExternal(context, href).then((_) => true);
  }
  if (baseUri != null) uri = baseUri.resolveUri(uri);

  if (baseUri != null && uri.removeFragment() == baseUri.removeFragment()) {
    return true; // "#section" on this same page
  }

  final slug = potomac24PostSlug(uri);
  if (slug != null) {
    final url = uri.toString();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArticleLinkScreen(slug: slug, url: url),
      ),
    );
    return true;
  }
  await openExternal(context, uri.toString());
  return true;
}

/// Loads a potomac24.com article by slug and shows it in the app.
/// Falls back to the browser if the link isn't a post (e.g. a WordPress page).
class ArticleLinkScreen extends StatefulWidget {
  const ArticleLinkScreen({super.key, required this.slug, required this.url});

  final String slug;
  final String url;

  @override
  State<ArticleLinkScreen> createState() => _ArticleLinkScreenState();
}

class _ArticleLinkScreenState extends State<ArticleLinkScreen> {
  Post? _post;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final post = await Services.api.postBySlug(widget.slug);
      if (!mounted) return;
      if (post == null) {
        // Not an article: show it on the website instead.
        await openExternal(context, widget.url);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      setState(() => _post = post);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    if (post != null) return ArticleScreen(post: post);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Open on web',
            icon: const Icon(Icons.public_rounded),
            onPressed: () => openExternal(context, widget.url),
          ),
        ],
      ),
      body: _error == null
          ? const Center(child: CircularProgressIndicator())
          : MessageState(
              icon: Icons.wifi_off_rounded,
              title: "Can't load this story",
              message: _error,
              actionLabel: 'Try again',
              onAction: _load,
            ),
    );
  }
}
