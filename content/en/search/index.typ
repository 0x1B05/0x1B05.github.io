#import "../_site.typ": page, copy
#show: page.with(route: "search/", title: copy.search_label)

= #copy.search_results

#html.p(class: "search-page__intro")[
  Enter keywords in the top search box to explore results across the whole site.
]

#html.div(id: "search-results", class: "search-page__results")[
  #html.p(class: "search-page__status")[Search is loading...]
]
