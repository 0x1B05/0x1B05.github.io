#import "./_site.typ": home-page, locale, reading-link
#import "../en/docs/registry.typ": ai-inference, arch-notes
#show: home-page.with(locale, [
  上海科技大学电子信息硕士在读，现为开源芯片生态 #link("https://openecos.com/")[ECOS 团队]成员。研究兴趣在计算机体系结构与性能分析，近期主要在做 AI 加速器方向的工作。
])

#reading-link(
  arch-notes,
  summary: "从乱序执行到缓存一致性，按主题整理的计算机体系结构笔记。",
)
#reading-link(
  ai-inference,
  summary: "从 FlashAttention 到 KV Cache，理解大模型推理中的注意力优化。",
)
