/// App-wide configuration for the Potomac24 WordPress backend.
class AppConfig {
  AppConfig._();

  static const siteUrl = 'https://potomac24.com';
  static const apiBase = '$siteUrl/wp-json/wp/v2';
  static const pageSize = 20;

  /// Category used for the home hero carousel.
  static const leadCategoryId = 181;

  /// Category used for the "Editor's Picks" strip.
  static const editorsPickCategoryId = 173;

  /// Layout-only categories: never shown as a label.
  static const hiddenCategoryIds = <int>{181, 182, 192, 193, 1, 173};

  /// Publisher identity, as registered with Google Play and D&B.
  static const legalName = 'POTOMAC24 LLC';
  static const brandName = 'Potomac24';
  static const contactEmail = 'editor@potomac24.com';
  static const contactPhone = '+1 (443) 821-6516';
  static const contactPhoneUri = 'tel:+14438216516';
  static const officeAddress =
      '11 W Mount Royal Ave, Baltimore, MD 21201-5718, USA';

  /// Byline shown when a post's author is not known.
  static const fallbackByline = 'Potomac24 Staff';

  /// WordPress author id → byline exactly as potomac24.com prints it.
  /// `/wp/v2/users` is blocked (401), so these are read from the site's
  /// article pages (2026-12-08). A public `author_name` REST field, when the
  /// site adds one, takes precedence over this map.
  static const authorNames = <int, String>{
    3: 'Staff Correspondent',
    9: 'Fairfield, CT',
  };

  static const socialLinks = <String, String>{
    'Facebook': 'https://facebook.com/potomac24',
    'X': 'https://x.com/potomac24',
    'YouTube': 'https://www.youtube.com/@potomac24-news',
    'Instagram': 'https://instagram.com/potomac24_',
    'LinkedIn': 'https://www.linkedin.com/company/potomac24',
  };
}

/// A browsable news section (WordPress category, children included).
class Section {
  final int id;
  final String name;
  final String blurb;

  const Section(this.id, this.name, this.blurb);
}

const kSections = <Section>[
  Section(125, 'Community News', 'Maryland, Virginia, DC & beyond'),
  Section(179, 'Entrepreneurship', 'Founders, startups & builders'),
  Section(129, 'Events & Opportunities', 'Pitches, workshops & funding'),
  Section(133, 'Campus360', 'University innovation & students'),
  Section(175, 'Business', 'Chambers, real estate & small biz'),
  Section(130, 'Tech – AI', 'Artificial intelligence & tech'),
  Section(137, 'Success Stories', 'Wins from the region'),
  Section(168, 'Space Ventures', 'The new space economy'),
  Section(156, 'Funding', 'Grants, rounds & investors'),
  Section(169, 'Spotlight', 'National, global & organizations'),
  Section(126, 'Lifestyle', 'Arts, food, health & travel'),
  Section(128, 'Editorial & Opinion', 'Perspectives & commentary'),
  Section(228, 'Video', 'Watch the latest'),
];
