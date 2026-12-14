# Potomac24 — To-Do

Sources: Antigravity audit (`../Antigravity/*.md`), verified against the code on 2026-11-26,
plus the items still open in `APP_PLAN.md`.
Priority: **P1** = fix soon, **P2** = worth doing, **P3** = nice-to-have / polish.

> ⚠️ **Do NOT apply these Antigravity fixes as written** — they break things:
> - **App 1.2 `per_page` formula** → page 1 gets 20, page 2+ falls back to 10 → duplicate page 2 and feed stops halfway. The 3-param limit is deliberate.
> - **App 1.1 "point `apiBase` at the Worker"** → Worker `/categories` has no `parent` and `categories=ID` ignores children → every section silently loses sub-category posts. Fix the Worker first (see W1).
> - **Web 2.3 remove `<main key={location.pathname}>`** → `ErrorBoundary` relies on it to clear crashed pages.
> - **Web 3.2 pgvector HNSW index** → similarity is computed in Python; the index would never be used.
> - **Web 3.3 batch pipeline commits** → per-article commit keeps progress if the 30-min job times out.

---

## 1. Flutter app (`app/`)

> 2026-12-01: all P1s fixed, plus 3 P2s (text-scale clamp, nested-scroll guard, search dispose guard). Splash (Android 12+) and in-app "24" marks replaced with the full potomac24 wordmark; old images in `assets/icon/_backup_p24/`.
> 2026-12-01 (2): UI/UX P2 batch done — hero scrim + light status icons over photos, top-biased crop for portrait images, Editor's Picks skeleton, save button on feed cards, offline banner with age + Retry, tappable section kicker.
> 2026-12-01 (3): performance P2 batch done — fonts bundled as real weight families (google_fonts removed; theme used to load only Regular and fake-bold everything), bundled category tree (`lib/data/category_seed.dart`), cache JSON built in the parse isolate, bookmarks load after first frame, split-per-ABI APKs. Play upload still needs a real signing key (release uses the debug key).
> 2026-12-01 (4): P3 polish — collapsed-bar title + reading progress, 720px reading width on tablets, `TextSizeControl`, search hint + recent searches, Saved filter / Clear all / in-place undo, feed rebuilds only its own slivers (`SliverMainAxisGroup`), APP_PLAN.md updated. Open P3s: design calls (carousel height, tabs vs Sections), author byline (needs API), web-only items.

### Bugs / correctness
- [x] **P1** Pagination error is silent — `_Footer` shows an empty box (`lib/ui/widgets/feed_list.dart` `_Footer`). Add a `loadMoreError` flag in `FeedController` (`lib/data/news_repository.dart`) and show "Couldn't load more · Tap to retry". Don't use `error != null && items.isNotEmpty` — that also fires after a failed refresh.
- [x] **P1** Failed pull-to-refresh gives no feedback once fresh data exists (`refresh()` sets `error`, but banner needs `showingCache`). Show a SnackBar.
- [x] **P1** Lead carousel shimmers forever if its feed fails/empty (`lib/ui/home/home_screen.dart` ~142-146 treats "no items" as loading). Collapse it on error/empty.
- [x] **P1** `onTapUrl` crashes on bad URLs and fails on relative / `#anchor` links (`lib/ui/article/article_screen.dart` ~249; same pattern ~322, 361, 398 and `lib/ui/settings/settings_screen.dart` ~12). Use `Uri.tryParse` + resolve against post link + try/catch. Open potomac24.com post links in-app (ArticleScreen) instead of the external browser.
- [x] **P1** Sections grid overflows: `mainAxisExtent: 148` is ~0.4px short already at 1.0× text and ~23px short at 1.3× (`lib/ui/home/sections_screen.dart` ~39). Derive height from `MediaQuery.textScalerOf(context)` or drop the rigid `Spacer` layout.
- [x] **P1** Editor's Picks strip `SizedBox(height: 262)` overflows from ~1.35× text scale (`home_screen.dart` ~220). Scale the height with the text scaler.
- [x] **P2** Stopgap: clamp text scale app-wide via `MaterialApp.builder` + `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)` (`lib/main.dart`). Still do the two fixes above.
- [x] **P2** `_onScroll` reacts to horizontal carousel/strip scrolls → loads page 2 early (`feed_list.dart` ~53-56). Add `if (n.depth != 0) return false;`.
- [x] **P2** Search: old `FeedController` is disposed while its request is in flight → `notifyListeners()` on disposed object (`lib/ui/search/search_screen.dart` ~60). Guard with a `_disposed` flag.
- [x] **P2** Offline banner says "offline" even on 5xx / timeout and shows no age (`feed_list.dart` ~79). Store `cachedAt` per feed in `CacheStore` and show "Updated 3h ago · Retry".

### Performance
- [x] **P1** `Post.readingMinutes` runs 3 regexes on every card rebuild (`lib/data/models.dart` ~110 → `lib/core/html_text.dart`). Compute once in `fromWp` (inside the parse isolate), store in `toJson`, fall back to computing when old cached JSON lacks it. *(Also violates APP_PLAN "no heavy work in build".)*
- [x] **P1** Fetches that never paginate download 10 full posts: lead keeps 5, `_Related` keeps 4 (`lib/data/wp_api.dart` ~70-86, `article_screen.dart` ~432). Send `per_page` **only** for one-shot fetches (lead, picks, related) — keep paginated feeds as they are.
- [x] **P2** Bundle fonts instead of runtime download (`lib/core/theme.dart` ~46, `pubspec.yaml`). Use the exact google_fonts asset file names, then set `GoogleFonts.config.allowRuntimeFetching = false`.
- [x] **P2** First-launch `/categories` blocks lead + picks for up to 8s (`news_repository.dart` ~45-97). Seed a bundled parent/child map so `_ready` completes immediately.
- [x] **P2** `CacheStore.write` runs `jsonEncode` of ~20 full posts on the UI thread (`lib/data/cache_store.dart` ~46). Build the cache string inside the existing `_parsePosts` isolate.
- [x] **P2** `Bookmarks.load()` decodes every saved article before the first frame (`main.dart` ~20-23). Load after `runApp` or in an isolate.
- [x] **P2** Release: ship `flutter build appbundle` (Play) or `--split-per-abi` (~19 MB vs 57 MB universal APK).
- [ ] **P3** Web only: feed caches put full HTML into `localStorage` (~5 MB cap, quota errors swallowed — `cache_store.dart` ~53-55). Store summaries only on web.
- [x] **P3** Every feed notify rebuilds the whole `CustomScrollView` + all visible cards (`feed_list.dart` ~67-73). Rebuild only the list sliver.
- [ ] **P3** Bound kept-alive tabs (14 tabs × `wantKeepAlive` inside `IndexedStack`) if memory becomes an issue.
- [ ] **P3** `Bookmarks.toggle` re-encodes the full saved list — fine unless users save many articles.

### UI / UX
- [x] **P2** Top gradient scrim over the article hero image — fixes dark status-bar icons over photos (`article_screen.dart` ~64-71).
- [x] **P2** Skeleton for Editor's Picks while loading on cold start (`home_screen.dart` ~214).
- [x] **P2** Hero image crops faces on portrait (800×1000) uploads — add top-biased `alignment` to `SmartImage` (`lib/ui/widgets/smart_image.dart`).
- [x] **P2** Bookmark icon + "saved" indicator on feed cards (`lib/ui/widgets/post_cards.dart`).
- [x] **P2** Tappable section kicker in article → SectionScreen (needs category → section lookup via parents).
- [x] **P3** Collapsed article app bar: show title + thin reading-progress bar.
- [x] **P3** Real author name in `_Byline` (2026-12-08): website byline via `AppConfig.authorNames` (id 3 = Staff Correspondent, 9 = Fairfield, CT), `author_name` REST field wins when the plugin adds it, else "Potomac24 Staff". Avatar still open. **New WP authors must be added to the map until the plugin ships.**
- [x] **P3** Settings: extract `TextSizeControl` from `TextSizeSheet` (double heading, 24 vs 16 padding).
- [x] **P3** Search: "Type at least 2 characters" hint; recent searches.
- [x] **P3** Saved: filter when >5 items, "Clear all" with confirm.
- [x] **P3** Tablet / web: `ConstrainedBox(maxWidth: 720)` on article + settings (only matters if tablet/web ships; manifest is portrait-only).
- [ ] **P3** Hero carousel height (~64–78% of body on phones) — consider capping ~360px so Editor's Picks peeks above the fold. *(design call)*
- [ ] **P3** Home tabs vs Sections tab duplication. *(design call — no data cost)*

### Flutter Web metadata (only if web ships)
- [ ] **P2** `web/index.html`: title `Potomac24`, real description (still "A new Flutter project.").
- [ ] **P2** `web/manifest.json`: description, `background_color` / `theme_color` → `#12305C`.
- [ ] **P2** Replace stock Flutter `web/favicon.png` and `web/icons/*` with Potomac24 icons.

### Still open from APP_PLAN.md
- [~] **P3** RSS fallback (`https://potomac24.com/feed/`) — listed in plan §2, not implemented. **Won't do:** RSS has no image sizes or categories; a `/wp-json/` block is fixed by the Phase 2 whitelist.
- [x] **P3** Update APP_PLAN.md to match reality: 13 sections (Funding + Video added), `app_state.dart` replaces `bookmarks.dart`/`settings.dart`, section feeds expand child categories client-side (firewall 3-param limit) instead of `include_children`.
- [ ] Phase 2 (blocked on Potomac24 IT): firewall whitelist for `/wp-json/`, Jobs API, structured event fields, push (FCM), deep-link files, store accounts + Firebase.

---

## 2. Cloudflare Worker (`worker/`)

- [ ] **W1 P1** Before pointing the app at the Worker:
  - return `parent` in `/wp/v2/categories` (`src/index.js` ~188)
  - support `categories[terms]=ID&categories[include_children]=true` (`index.js` ~153)
  - lift the app's `_maxParams = 3` when `apiBase` is the Worker
- [ ] **W2 P1** Provision D1 and set the real `database_id` in `wrangler.toml` (~17, still all-zero placeholder), deploy, then switch `AppConfig.apiBase`.
- [ ] **W3 P2** Multi-category list query does `GROUP BY … ORDER BY … LIMIT/OFFSET` and reads every matching row (`index.js` ~158). Rework to use the index (matters for D1 free-tier row reads).
- [ ] **W4 P3** Slim list without `content.rendered` — only after ArticleScreen fetches `/posts/:id` and bookmarks/readingMinutes are adapted.
- [ ] **W5 P3** `caches.default` edge cache — requires a custom domain (no effect on `*.workers.dev`).

---

## 3. NewsAI web desk (`../NewsAI/`)

### Already fixed (since the Antigravity scan)
- [x] Route lazy-loading (entry chunk 176 KB gz)
- [x] ReviewDesk remount state loss (`key={q.data.id}`)
- [x] All `window.confirm()` → `ConfirmDialog`
- [x] Queue search in URL, page reset, clear button
- [x] Review delete loading / error / invalidation; Sources + Settings `onError`
- [x] UTC chart labels; `next_run` uses :05
- [x] Settings copy bugs ("· 1 key", "Gemini_web")
- [x] theme / oxlint split
- [x] Review edit mode covers summary, key points, tags

### Open
- [ ] **P1** Error + Retry state on Queue (blank grid), Stories, Sources, Settings (endless skeleton) — shared `<ErrorState>`.
- [ ] **P1** Backend over-fetch: every `selectinload(RawArticle)` loads full `text`, 768-dim `embedding`, `facts` (`backend/app/api/articles.py` ~44, `stories.py` ~35-44, `dashboard.py` latest_drafts). Add `defer()` / `load_only()`.
- [ ] **P1** Render cold start: add request timeout in `frontend/src/lib/api.ts`, ping `/api/health` on Login mount, show "Waking up server…" after ~3s.
- [ ] **P2** Unsaved-edit guard for in-app navigation (Review Back/sidebar/Ctrl+K; Settings prompt tab switch + History "Load"). Note: `useBlocker` needs `createBrowserRouter` — app uses `<BrowserRouter>`.
- [ ] **P2** Provenance hover-only → click-to-pin + inline source pills (`Review.tsx` ~305, ~403).
- [ ] **P2** `--c-faint` contrast fails AA in both themes (`index.css` ~21, ~52); pick darker than `#6e6c65` (still 4.48 on panel-2).
- [ ] **P2** Mobile drawer: Escape, `role="dialog"`, `aria-modal`, scroll lock, focus trap (`Layout.tsx` ~65-77).
- [ ] **P2** Remove `backdrop-blur-sm` from `Card` (`components/ui.tsx` ~54) and `background-attachment: fixed` (`index.css` ~125).
- [ ] **P2** `GZipMiddleware(minimum_size=1000)` in `backend/app/main.py` (check prod `Content-Encoding` first).
- [ ] **P2** `<MotionConfig reducedMotion="user">` in `main.tsx` (Login ticker ignores reduced motion).
- [ ] **P2** Queue: failed refetch silently shows stale cards (`keepPreviousData`).
- [ ] **P3** Dashboard: merge its 11 sequential queries; it polls every 30s (3s during a run).
- [ ] **P3** Lazy-load `CommandPalette` (`cmdk` still in entry chunk); fix "Ctrl K" label on macOS.
- [ ] **P3** `max-w-[68ch]` on Review prose.
- [ ] **P3** Prev/Next draft + keyboard triage (J/K/A/R/E) on Review.
- [ ] **P3** Empty-Dashboard onboarding card (Add sources → Run pipeline → Review).
- [ ] **P3** `image_credit` editable in Review edit mode.
- [ ] **P3** Chart buckets are rolling 60-min windows but labelled as whole hours (`dashboard.py` ~16-24).
- [ ] **P3** Pipeline: parallelise HTTP in `step_fetch` / `step_extract` (keep DB work on main thread — Session isn't thread-safe).
- [ ] **P3** B-tree indexes on `story_clusters(first_seen, updated_at)`, `generated_articles(category)` — manual `CREATE INDEX` (no migrations).

### Won't do
- Remove `<main key>` · HNSW index · batch commits · `manualChunks` · self-host fonts (preconnect already there) · parallel image search (usually 3 calls).
