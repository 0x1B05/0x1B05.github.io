#import "./_site.typ": locale, home-page, reading-link
#import "../en/docs/registry.typ": arch-notes, ai-inference
#show: home-page.with(locale, [
  我在上海科技大学读电子信息硕士，参与一生一芯。这里记录我学习处理器微架构、调试模拟器和启动 Linux 的过程。
])

#reading-link(arch-notes, summary: "从乱序执行到缓存一致性，按主题整理的计算机体系结构笔记。")
#reading-link(ai-inference, summary: "从 FlashAttention 到 KV Cache，理解大模型推理中的注意力优化。")
