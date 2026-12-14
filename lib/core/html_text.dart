/// Lightweight HTML helpers for titles / excerpts (no DOM parsing).
class HtmlText {
  HtmlText._();

  static final _tags = RegExp(r'<[^>]*>', multiLine: true);
  static final _entity = RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);');
  static final _spaces = RegExp(r'\s+');

  static const _named = <String, String>{
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'hellip': '…',
    'ndash': '–',
    'mdash': '—',
    'lsquo': '‘',
    'rsquo': '’',
    'ldquo': '“',
    'rdquo': '”',
    'copy': '©',
    'reg': '®',
    'trade': '™',
    'bull': '•',
  };

  static String decode(String input) {
    return input.replaceAllMapped(_entity, (m) {
      final e = m.group(1)!;
      if (e.startsWith('#x') || e.startsWith('#X')) {
        final code = int.tryParse(e.substring(2), radix: 16);
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      if (e.startsWith('#')) {
        final code = int.tryParse(e.substring(1));
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      return _named[e] ?? m.group(0)!;
    });
  }

  /// Strips tags, decodes entities and collapses whitespace.
  static String plain(String html) {
    final text = decode(html.replaceAll(_tags, ' '));
    return text.replaceAll(_spaces, ' ').trim();
  }

  /// Plain excerpt without WordPress "Read more" / "[…]" tails.
  static String excerpt(String html) {
    var t = plain(html);
    t = t.replaceAll(RegExp(r'\s*\[…\]\s*$'), '…');
    t = t.replaceAll(
      RegExp(r'\s*(Read more|Continue reading).*$', caseSensitive: false),
      '',
    );
    return t;
  }

  static int readingMinutes(String html) {
    final words = plain(html).split(' ').where((w) => w.isNotEmpty).length;
    final m = (words / 220).ceil();
    return m < 1 ? 1 : m;
  }
}
