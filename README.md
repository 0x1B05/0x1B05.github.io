# 0x1B05.github.io

Personal bilingual site for notes, blog posts, and profile pages, built with Typst and exported as static HTML.

Production URL: `https://0x1B05.github.io/`

## Requirements

- `typst >= 0.15.0` (use the version pinned in [deploy.yml](.github/workflows/deploy.yml) to match CI)
- `make`
- `node`
- `npm`
- `python3` for local preview

## Local Development

Install JavaScript dependencies first:

```sh
npm install
```

Build the site:

```sh
make html
```

Start a live preview of the whole site:

```sh
make preview
```

`make preview` builds the site and serves it at `http://localhost:8000`. Saving
a page's `index.typ` starts a Typst watcher automatically. The three most
recently edited pages keep their compiler caches for fast follow-up saves.
Make handles the other pages affected by shared templates, images, and metadata.
The browser reloads changed pages, or all open pages for asset updates.
Pagefind runs in the background after edits settle.

To use a different port:

```sh
make preview PORT=9000
```

## Deployment

Build the GitHub Pages artifact locally:

```sh
make pages
```

This writes the final output to `_site/` and creates `_site/.nojekyll`.

Deployment is automated by [`.github/workflows/deploy.yml`](./.github/workflows/deploy.yml). Every push to `main` rebuilds the site and publishes `_site/` to GitHub Pages.

Because this repository is the user-site repository `0x1B05.github.io`, the site is deployed at the root domain and paths are written against `/`, not a project subpath.

## Repository Layout

- `content/`
  Bilingual site content under `content/en/` and `content/zh/`
- `assets/`
  Shared CSS, JavaScript, logos, profile image, and thumbnail assets
- `config.typ`
  Shared site shell, routing helpers, localized copy, and reusable content helpers
- `Makefile`
  Build, preview, and Pages-oriented targets
- `scripts/preview.py`
  Incremental site preview and browser live reload (`make preview`)

## Maintenance Notes

- Add or edit pages under `content/en/` and `content/zh/`.
- Shared shell behavior usually belongs in `config.typ` or `assets/site.css`.
- This site intentionally targets the root user-site domain, so paths and search assets are written against `/`.
