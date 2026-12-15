# AGENTS.md

## Project Overview

This repository is the personal website `0x1B05.github.io` — a bilingual (English / Chinese) static site with notes, docs, blog posts, and an about page, published at `https://0x1B05.github.io/`.

The site is written in **Typst** and compiled to static HTML with `typst compile --features html --format html`. There is no traditional application runtime: the "source code" is Typst markup plus a small set of hand-written CSS/JS assets, and the build output (`_site/`) is deployed directly to GitHub Pages. Because this is a GitHub *user-site* repository, the site lives at the domain root — all internal URLs are written absolute against `/`, never against a project subpath.

### Requirements

- `typst >= 0.15.0` (CI version pinned in `.github/workflows/deploy.yml`)
- `make`
- `node` + `npm` (only for Pagefind search indexing; the single npm dependency is `pagefind` in `package.json`)
- `python3` (only for the local preview server)

## Repository Layout

- `config.typ` — the shared site shell. Exports `site-web`/`template` (the page template that emits `<html>`, header/nav, search box, language switcher, theme switcher, footer), URL helpers (`site-url`, `locale-url`, `normalize-route`), localized copy tables (`locale-copy`), and reusable components (callouts like `note`/`tip`/`warning`, `doc-toc`, `content-card`, series helpers `series-context`/`series-navbar`/`series-index`). Shared shell changes usually belong here or in `assets/site.css`.
- `content/` — all pages, mirrored per locale: `content/en/…` and `content/zh/…` are parallel trees, plus the language-gateway landing page `content/index.typ`. Every page is an `index.typ` inside a directory; page-local images live in an `imgs/` subdirectory next to it.
- `assets/` — CSS and JS copied verbatim to `_site/assets/`:
  - `site.css` — the only stylesheet (theme tokens via `light-dark()`, layout, component styles); there is no external CSS dependency.
  - `fonts/et-book/` — self-hosted ET Book serif (WOFF + MIT LICENSE) declared in `site.css`.
  - `fonts/tex-gyre-termes-math/` — self-hosted TeX Gyre Termes Math (WOFF2 + GUST Font License), used for MathML output so formulas do not depend on system math fonts.
  - `theme-bootstrap.js` — runs in `<head>` before first paint to apply the stored/system theme.
  - `theme-switcher.js`, `language-switcher.js`, `language-redirect.js`, `dropdown.js` — header controls and root-gateway redirect; `dropdown.js` drives every dropdown menu (language, theme, search) via `data-dropdown` attributes; preferences are persisted in `localStorage` under keys like `site-theme`.
  - `search.js` — client-side search UI backed by the Pagefind index at `/pagefind/`.
  - Logos (`logo-light.svg`, `logo-dark.svg`), `profile.png`. Card thumbnails go in `assets/content-thumbnails/`.
- `Makefile` — the entire build pipeline (see below).
- `scripts/preview.py` — incremental preview server for `make preview`. Serves `_site`, reads `/assets/` from the repository, and injects a live-reload client into HTML responses.
- `.github/workflows/deploy.yml` — CI/CD to GitHub Pages.
- `_site/` — generated build output; never edit by hand. `.deps/` (typst-generated Make depfiles), `node_modules/`, `.reference/`, and `plans/` are also local-only and gitignored.

## Content model

- Build and preview discover `content/**/index.typ` outside directories beginning with `_`. Keep page-local images in a sibling `imgs/` directory.
- Use kebab-case slugs and name blog directories by topic. Each route matches the directory relative to its locale root and ends with a slash.
- Mirror routes across languages by default. For single-language content, set `alternate-route: "docs/"` or `alternate-route: "blog/"` in its metadata to send readers to the other language's section. A series shares that setting with all its chapters.
- Each locale's `_site.typ` re-exports `config.typ` and provides `locale`, localized `copy`, and the locale-bound `page` template. Import helpers from there so editing a landing page only rebuilds that page.

## Writing Content

### Anatomy of a page

Use the locale's `page` template for custom pages such as `content/en/about/index.typ`, where the browser title and visible heading differ.

```typst
#import "../_site.typ": page
#show: page.with(route: "about/", title: "About Me")

= 0x1B05

Content goes here.
```

### Adding a blog post or standalone docs note

1. Create `content/<locale>/blog/<slug>/_meta.typ` (or `docs/<slug>/_meta.typ` for a note). The page and its card share this entry. The card's `label` is optional.

```typst
#let entry = (
  locale: "en",
  title: "<post title>",
  summary: "<one-line summary>",
  route: "blog/my-post/",
  thumbnail: "<thumbnail.svg>",
)
```

2. Write the body in the adjacent `index.typ`. The template sets the browser title and renders the level-one heading.

```typst
#import "../../_site.typ": entry-page
#import "./_meta.typ": entry
#show: entry-page.with(entry)

Content goes here.
```

3. Import the entry in the section's `registry.typ` and list it in display order. Use `post-registry` for posts (newest first) and `note-registry` for docs notes. See `content/en/docs/ai-inference/` and `content/en/docs/registry.typ` for a working example.

```typst
#import "./my-post/_meta.typ": entry as my-post
#let post-registry = (my-post,)
```

### Adding a docs series

A **series** is a directory `content/<locale>/docs/<series-slug>/` containing:

1. `series.typ` — the series metadata (excluded from page compilation):

```typst
#let series = (
  locale: "en",
  title: "<series title>",
  summary: "<one-line summary for the docs landing card>",
  route: "docs/my-series/",
  thumbnail: "<thumbnail.svg>",
  chapters: (
    (
      slug: "01-first",
      title: "<chapter title>",
      summary: "<one-line summary>",
    ),
    // more chapters, in reading order
  ),
)
```

2. Bind the chapter template in the series' `_defs.typ`. Add imports shared by chapters here.

```typst
#import "../../_site.typ": *
#import "./series.typ": series
#let chapter = series-chapter.with(series)
```

3. Chapter pages live at `<slug>/index.typ`. Each `slug` matches the whole directory name, including its numeric prefix. The order in `chapters` determines chapter numbering, previous and next links, and where reading starts.

```typst
#import "../_defs.typ": *
#show: chapter.with(path("."))

…content…
```

Keep `path(".")` in the chapter's `index.typ` so it resolves to that directory. The template looks up exactly one matching chapter in `series.typ` and uses its title for both the browser tab and page heading. Add chapter-specific imports before the show rule.

4. Create the series landing page `index.typ` in the series directory.

```typst
#import "../../_site.typ": series-index
#import "./series.typ": series
#show: series-index.with(series)

<introduction>
```

5. In `content/<locale>/docs/registry.typ`, import the series with `#import "./my-series/series.typ": series as my-series` and add `my-series` to `series-registry`.

### Components and boxes

Callouts (`note`, `tip`, `example`, `definition`, `warning`) render as titled boxes; the default title comes from `locale-copy` in `config.typ`, follows the page language automatically, and can be overridden with `title:`:

```typst
#note[Something worth remembering.]
#warning(title: "Do not do this")[The explanation.]
```

`site-web` sets `text(lang: …)`. Locale-aware components (`callout-kind`, `doc-toc`) read it through a `context` block at layout time. A local `set text(lang: "en")` scope, like the bibliography block in the zh about page, also changes the automatic locale inside that scope.

Other building blocks:

- `#doc-toc()` — collapsible table of contents for chapters and standalone notes. The "Contents"/"目录" title follows the page language.
- `#margin-note[…]` — small in-flow aside (also used for "further reading" link blocks). Numbered notes written as `#sidenote[…]` (`#footnote[…]` also works) render as superscript markers that reveal their body in a hover/focus popup, and figure captions render like a paper — above tables, below images and diagrams — the site does not use page-margin notes; the layout is a single centered column.
- `#bibliography("refs.bib", title: none)` — paper citations; keep the .bib file next to the page, cite with `@key`, and give the section its own `==` heading (`title: none` suppresses the built-in one, which renders one level too large). On zh pages, wrap it in `#{ set text(lang: "en"); bibliography(…) }` so English entries keep English IEEE connectors instead of zh-localized ones.
- `#figure(image("imgs/<file>.svg"), caption: […])` — captioned figure. `#figure(table(…), caption: […])` gets a numbered "Table N" caption above the table; image/diagram captions stay below.
- `#figure(table(…), caption: […], numbering: none)` — unnumbered caption above the table, for worked-example table names (e.g. "Register File (RF)") that should not consume a "Table N" number; the caption renders as the body alone, without supplement or number, and unnumbered figures do not step the counter.
- `#table-pair(left, right)` — two tables side by side (stacked on narrow screens). Each side is usually its own unnumbered table figure; for a shared group title, wrap the pair itself in `#figure(table-pair(…), caption: […], kind: table, numbering: none)`.
- `#figure(html.frame(<cetz/finite call>), caption: […])` — cetz/finite diagrams; the HTML export drops them unless wrapped in `html.frame`. Shared diagram sources live in a series-local `_diagrams/` directory (see `docs/arch-notes/`). Also note that `#grid` and `#align` contents are dropped by the HTML export and must be unwrapped. Diagrams are always drawn for a light page; in dark mode `site.css` inverts `figure > svg`/`figure > img` with `filter: invert(…) hue-rotate(180deg)`, which flips the canvas dark while keeping annotation colors recognizable — so keep drawing diagrams in the light palette only.
- `#content-card(href, thumbnail, title, description, label: …)` — landing-page card; the thumbnail is referenced by bare filename and loaded from `assets/content-thumbnails/`.
- `#entry-cards(entries)` — renders a registry in display order. The blog and docs sections use `#show: section-page.with(locale, "blog")` or `"docs"` for the localized heading and browser title.
- `#show: home-page.with(locale, [<intro>])` — renders the profile and recommended reading section. Import entries by name from a docs registry and add `#reading-link(entry)` for each selection. Use `summary:` for a translated summary. The title, URL, and language come from the entry.
- `#docs-landing(locale, series-registry, note-registry)` — renders the series and note lists. Empty sections are omitted. If both registries are empty, it shows the localized `docs_empty` message.
- `#show: series-index.with(series)` — renders the title and introduction, then the chapter count, first-chapter link, and numbered list from `series.chapters`.
- `#show: chapter.with(path("."))` — renders the chapter title, TOC, and previous/home/next navigation above and below the body.
- `#quote(block: true, attribution: […])[…]` — block quote; a template show rule keeps the attribution inside the quote as a small footer line instead of a detached paragraph.
- Standard Typst markup works as usual: `= headings`, `- lists`, `` `code` ``, fenced code blocks, `#link(url)[…]`, `#image("imgs/…")`.

### Adding a new callout kind

The five kinds share one implementation (`callout-kind` in `config.typ`), so a new kind (say `important`) takes two small edits:

1. `config.typ` — add a one-line wrapper next to the existing ones:
   ```typst
   #let important(body, title: auto, locale: none) = callout-kind("important", body, title: title, locale: locale)
   ```
2. `config.typ` — add the default title to both `locale-copy` tables (the field name must be `callout_` + the kind name): `callout_important: "重要",` in the zh table and `callout_important: "Important",` in the en table.
3. `assets/site.css` — add one accent line next to the other kinds (light and dark values in a single `light-dark()`; the tinted background is derived from the accent via `color-mix`, so nothing else is needed):
   ```css
   .callout--important { --callout-accent: light-dark(#3a7ca5, #81a1c1); }
   ```

The default title follows the page language automatically (via `context text.lang`), so no per-locale binding step is needed.

## Build and Test Commands

Install JS dependencies once (provides `./node_modules/.bin/pagefind`):

```sh
npm install
```

Build the full site into `_site/` (compiles every page, copies `assets/`, builds the Pagefind search index):

```sh
make html
```

Build and watch the entire site at `http://localhost:8000` (override with `make preview PORT=9000`). Edits automatically rebuild and reload affected pages:

```sh
make preview
```

Clean build for GitHub Pages (also creates `_site/.nojekyll`):

```sh
make pages        # alias: make github-pages
```

Clean generated output:

```sh
make clean
```

### How the Makefile works

- `TYP_FILES` lists public `index.typ` files. Each `content/<path>/index.typ` maps to `_site/<path>/index.html` via `typst compile --root .. --features html --format html`.
- Both `typst compile` and `typst watch` write `.deps/<path>/index.d` with the same relative HTML target. Make uses these rules to track imports, images, bibliographies, and packages. Missing depfiles and removed inputs trigger recompilation of the affected pages.
- `make assets` copies changed files individually and removes obsolete copies. `make html` also removes obsolete HTML and depfiles before indexing.
- `make search-index` rebuilds Pagefind when pages change, a page is removed, `package-lock.json` changes, or a search entry point is missing. Pagefind builds in `.deps/pagefind/` with `--force-language en` and replaces `_site/pagefind/` on success. CSS and JS edits alone skip indexing.
- `make preview` runs `make html` on startup and watches `content/`, `assets/`, `config.typ`, `Makefile`, and `package-lock.json`. The three most recently edited public `index.typ` files use persistent `typst watch` processes. `make render` handles other affected pages and assets, using `-o` to leave watched HTML to Typst.
- SSE reloads changed pages or all tabs for asset updates. After edits settle, `make preview-index` indexes rendered HTML in the background. A save during indexing schedules a follow-up scan.

## Code Style and Conventions

- Typst: use the `html.*` element API (`html.div`, `html.elem("svg", attrs: …)`, etc.) for markup; keep localized strings out of content files — extend the `locale-copy` table in `config.typ` instead. Helper names use kebab-case (`series-navbar`, `content-card`); CSS classes use BEM-ish names (`theme-switcher__option--dark`).
- JavaScript: plain ES5-compatible IIFEs, no imports/build step, `const`-heavy, defensive `try/catch` around `localStorage` and `matchMedia`. `theme-bootstrap.js` must stay dependency-free and synchronous because it runs before first paint.
- Keep prose and comments in the same bilingual spirit as the rest of the repo: shell/config code and docs are English; page content exists in both `en` and `zh`.

## Deployment

`.github/workflows/deploy.yml` runs on every push to `main` (and manually): checkout → Node 24 → `npm ci` → Typst via `typst-community/setup-typst` → `make pages` → upload `_site/` as a Pages artifact → deploy to GitHub Pages. There is no separate deploy command to run locally; `make pages` reproduces exactly what CI builds.

## Security Considerations

- No secrets or credentials are stored in the repo; the only npm dependency is Pagefind, pinned via `package-lock.json` and installed with `npm ci` in CI.
- Generated HTML loads no third-party resources at all: CSS, fonts, and JS are self-hosted under `assets/` (ET Book is vendored in `assets/fonts/et-book/` under MIT).
- Never edit `_site/` directly and never commit it (gitignored); treat `.deps/`, `node_modules/`, `.reference/`, and `plans/` as local-only.
