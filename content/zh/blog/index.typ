#import "../_site.typ": locale, section-page, entry-cards
#import "./registry.typ": post-registry
#show: section-page.with(locale, "blog")

#entry-cards(post-registry)
