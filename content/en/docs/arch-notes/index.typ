#import "../../_site.typ": series-index, series-cards
#import "./series.typ": series
#show: series-index.with(series)

Thematic notes on computer architecture, migrated from my DDCA / FoCA Spring 2025 material. The topics lean toward architecture rather than the course itself: simulation methodology, out-of-order and speculative execution, branch prediction, specialized execution models, multiprocessors and coherence, interconnects, the memory system, prefetching, and virtual memory.

== Chapters

#series-cards(series)
