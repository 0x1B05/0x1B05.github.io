#import "./_site.typ": locale, home-page, reading-link
#import "./docs/registry.typ": arch-notes, ai-inference
#show: home-page.with(locale, [
  I’m a master’s student in Electronic Engineering at ShanghaiTech University and a member of One Student One Chip.
  I write about CPU microarchitecture, debugging simulators, and bringing up Linux.
])

#reading-link(arch-notes)
#reading-link(ai-inference)
