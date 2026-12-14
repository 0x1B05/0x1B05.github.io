#import "../config.typ": site-web, site-home-url, site-url, brand-logo, locale-url, content-card

#show: site-web.with(
  title: "Choose a language",
  lang: "en",
  header-links: (
    (site-home-url(), brand-logo(), "brand"),
  ),
  // Redirect before first paint; the gateway page should never flash.
  head-scripts: (site-url("assets/language-redirect.js"),),
)

= Choose Your Language

#html.div(class: "locale-gateway")[
  #html.p(class: "locale-gateway__intro")[
    Pick the language you want to browse in. This entry page will redirect automatically when JavaScript is available, while both localized versions remain directly linkable and work without scripting.
  ]

  #html.div(class: "locale-gateway__links")[
    #content-card(
      locale-url("en"),
      none,
      "Open the English site",
      "Browse the home page, docs, blog, and about page under /en/.",
      label: "English",
    )
    #content-card(
      locale-url("zh"),
      none,
      "进入中文站点",
      "查看首页、文档、博客与关于页面，路径位于 /zh/。",
      label: "中文",
    )
  ]
]

== Why There Are Two Prefixes

- `/en/` and `/zh/` keep every page shareable in a stable language-specific URL.
- The header switcher on localized pages sends readers to the matching route in the other language.
- This root page stays intentionally small so GitHub Pages has a clean default entry point.
