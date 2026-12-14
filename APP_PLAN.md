# Potomac24 — Flutter App

Native iOS / Android reader app for **https://potomac24.com** (WordPress).
Phase 1 runs entirely on the site's existing public WordPress REST API — no backend work needed.

---

## 1. Goals

| Goal | How |
|---|---|
| **Nice UI** | Brand navy `#12305C` + red `#E4252B` (from logo), editorial serif headlines, clean cards, light & dark themes |
| **Fast UI** | Cache-first loading (show stored feed instantly, refresh in background), slim API payloads, gzip, paginated lazy lists, skeleton loaders instead of spinners |
| **Sharp pixels** | Pick the right WordPress image size for each slot × device pixel ratio; decode images at display size (`memCacheWidth`) → crisp and low memory |
| **Smooth rendering** | `const` widgets, slivers, `RepaintBoundary` on cards, no heavy work in `build`, HTML parsed once per article |

## 2. Data source (live, verified)

Base: `https://potomac24.com/wp-json/wp/v2`

| Use | Endpoint |
|---|---|
| Feed (with content + image) | `/posts?_embed=wp:featuredmedia&per_page=20&page=N` |
| Section feed (incl. sub-categories) | `/posts?_embed=wp:featuredmedia&categories=ID,CHILD1,CHILD2…&page=N` |
| Search | `/posts?_embed=wp:featuredmedia&search=QUERY&page=N` |
| Article from a link | `/posts?_embed=wp:featuredmedia&slug=SLUG` |
| Categories | `/categories?per_page=100&_fields=id,name,parent` |
| Pagination | `X-WP-TotalPages` response header |

**Firewall limit:** the site's firewall (Imunify360) returns HTTP 403 for any
request with 4 or more query parameters. So `categories[terms]` +
`categories[include_children]` can't be used: the app expands a section to its
sub-categories itself (from the category tree) and sends one `categories=` list.
Paginated section/search feeds have no room for `per_page` (WordPress default
of 10 per page); one-shot fetches (lead, picks, related) do send it.
The category tree is bundled in `lib/data/category_seed.dart` so the first
launch doesn't wait for `/categories`.

RSS fallback (`/feed/`) is not implemented: it carries no image sizes or
categories, and a firewall block on `/wp-json/` is fixed by the Phase 2
whitelist instead.

Image sizes available: `thumbnail 150`, `foxiz_crop_g1 330×220`, `g2 420×280`, `g3 615×410`, `860x560 → 800×560`, `medium_large 768`, `full`.

Editorial flag categories (`Lead`, `Lead-2nd`, `Lead-3rd`, `Highlights`) are used for layout only and are hidden as labels.

## 3. Features — Phase 1 (this build)

- **Home**: hero lead story carousel, Editor's Picks strip, latest news list, section tabs
- **Sections** (13): Community News, Entrepreneurship, Events & Opportunities, Campus360, Business, Tech–AI, Success Stories, Space Ventures, Funding, Spotlight, Lifestyle, Editorial & Opinion, Video
- **Article reader**: hero image with top scrim, rich HTML body, adjustable text size, share, save, open in browser, "More from <section>", tappable section label, title + reading progress in the collapsed bar; potomac24.com links open in the app
- **Search** with debounce, infinite scroll, recent searches
- **Saved** articles (bookmarks, stored offline incl. full text), save button on feed cards, filter + "Clear all" with undo
- **Offline**: last loaded feeds cached to disk; banner says offline vs. server error, how old the stories are, and offers Retry
- **Settings**: theme (system / light / dark), text size
- Pull-to-refresh, infinite scroll, skeleton loading, error + retry states (including "Couldn't load more")

## 4. Phase 2 — needs Potomac24 IT team

1. Whitelist app traffic in Cloudflare / Wordfence (no bot challenge on `/wp-json/`)
2. Jobs API (WP Job Manager `job-listings` endpoint currently returns `[]` / not exposed)
3. Structured event fields (start/end, venue, online URL, organizer, price, registration URL)
4. Push: publish webhook or "Send push" option → Firebase Cloud Messaging
5. Deep links: `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`
6. Apple Developer + Google Play accounts (company-owned), Firebase project

## 5. Architecture

```
lib/
  main.dart                  app entry, theme + settings wiring
  core/
    config.dart              base URL, sections list, hidden categories
    theme.dart               colors, typography, light/dark themes
    html_text.dart           entity decoding / strip tags
    time_ago.dart            relative dates
    text_metrics.dart        measures text so fixed-height layouts grow with font size
  data/
    models.dart              Post, FeaturedImage, PostPage
    wp_api.dart              HTTP client (3-param firewall limit, timeouts, parsing in an isolate)
    cache_store.dart         disk JSON cache (offline + instant start)
    category_seed.dart       bundled category tree (generated)
    news_repository.dart     category tree + cache-first feed loading
    app_state.dart           Settings (theme, text size, recent searches) + Bookmarks
  ui/
    shell.dart               bottom navigation
    home/                    home screen, hero carousel, section tabs
    article/                 article reader, in-app link handling (links.dart)
    search/                  search screen
    saved/                   bookmarks screen
    settings/                settings screen
    widgets/                 post cards, smart network image, skeletons, states
```

State: lightweight `ChangeNotifier` + `ListenableBuilder` (no heavy framework).

## 6. Packages

`http`, `cached_network_image`, `flutter_widget_from_html_core`,
`shared_preferences`, `path_provider`, `share_plus`, `url_launcher`.
Fonts (Inter, Source Serif 4; SIL OFL) are bundled in `assets/fonts/`, one
file per weight, not downloaded at runtime.

## 7. Run

```bash
cd app
flutter pub get
flutter run            # device / emulator
flutter run -d chrome  # quick preview (web)
flutter build apk --release --split-per-abi   # ~20 MB per APK
flutter build appbundle                        # Play Store (needs a real signing key)
```
