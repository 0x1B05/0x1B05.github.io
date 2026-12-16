#import "@preview/cetz:0.5.2"
#import cetz.draw: *

#let ink = rgb("#26394d")
#let muted = rgb("#526678")
#let rule = rgb("#cdd6dd")
#let teal = (edge: rgb("#14695e"), fill: rgb("#d6efe7"))
#let blue = (edge: rgb("#285592"), fill: rgb("#deebfc"))
#let amber = (edge: rgb("#914d13"), fill: rgb("#ffebcb"))
#let coral = (edge: rgb("#a63d40"), fill: rgb("#fbe4e5"))
#let heads = ("A", "B", "C", "D")

#let label(x, y, body, size: 12pt, color: ink, anchor: "center") = {
  content((x, y), text(size: size, fill: color, body), anchor: anchor)
}

#let cell(x, y, w, h, body, palette, size: 12pt, name: none) = {
  rect(
    (x - w / 2, y - h / 2), (x + w / 2, y + h / 2),
    radius: .09, fill: palette.fill, stroke: .8pt + palette.edge, name: name,
  )
  label(x, y, body, color: palette.edge, size: size)
}

#let scores = ((2, 3, 1, 4), (7, 1, 4, 2), (4, 3, 8, 6), (1, 6, 5, 3))
#let neutral = (edge: muted.lighten(12%), fill: white)

#let lane-mapping() = cetz.canvas(length: 26pt, padding: .15, {
  for (offset, across, title, palette) in (
    (0, true, "Seq-wise", teal),
    (8.6, false, "Head-wise", blue),
  ) {
    label(offset + 2.25, 2.2, strong(title), color: palette.edge, size: 15pt)
    for i in range(4) {
      label(offset + i * 1.5, 1.12, $t_#(i + 1)$, color: muted, size: 14pt)
      label(offset - 1.3, -i * 1.16, strong(heads.at(i)), color: muted)
    }
    for (i, row) in scores.enumerate() {
      for (j, score) in row.enumerate() {
        let selected = if across { i == 0 } else { j == 0 }
        cell(
          offset + j * 1.5, -i * 1.16, 1.34, 1,
          if selected { strong(str(score)) } else { str(score) },
          if selected { palette } else { neutral },
          size: 15pt,
        )
      }
    }
  }
})

#let lane-detail(palette, lane-at) = cetz.canvas(length: 26pt, padding: .2, {
  let pitch = 1.68
  for (i, head) in heads.enumerate() {
    label(i * pitch, 1.25, $t_#(i + 1)$, color: muted, size: 14pt)
    label(-1.12, -i * pitch, strong[Head #head], color: muted, anchor: "east")
  }
  for (i, row) in scores.enumerate() {
    for (j, score) in row.enumerate() {
      let lane = lane-at(i, j)
      let value = if lane == none { str(score) } else {
        align(center, stack(spacing: 3pt, strong(str(score)), text(size: 10pt)[lane #lane]))
      }
      cell(j * pitch, -i * pitch, 1.5, 1.5, value, if lane == none { neutral } else { palette }, size: 15pt)
    }
  }
})

#let seq-wise-mapping() = lane-detail(teal, (head, pos) => if head == 0 { pos })
#let head-wise-mapping() = lane-detail(blue, (head, pos) => if pos == 0 { head })

#let stage(x, title, color) = label(x, 1, strong(title), color: color, anchor: "base")

#let arrow(from, to) = on-layer(-1, {
  line(
    from, to, stroke: .8pt + muted,
    mark: (end: ">>", fill: muted, scale: .68),
  )
})

#let sync-boundary(x, title, bottom) = {
  stage(x, title, coral.edge)
  line(
    (x, .48), (x, bottom - .48),
    stroke: (paint: coral.edge, thickness: .9pt, dash: "dashed"),
  )
}

#let vector-chaining() = cetz.canvas(length: 25pt, padding: .2, {
  stage(0, "vmul.vv", teal.edge)
  stage(4.1, "bypass", muted)
  stage(8.2, "vadd.vv", blue.edge)
  stage(12.1, "result", muted)

  for i in range(4) {
    let y = -1.4 * i
    let mul = "mul-" + str(i)
    let add = "add-" + str(i)
    cell(0, y, 3.8, .96, $"v2"[#i] times "v3"[#i]$, teal, name: mul)
    label(4.1, y, $"v1"[#i]$)
    cell(8.2, y, 3.8, .96, $"v1"[#i] + "v5"[#i]$, blue, name: add)
    label(12.1, y, $"v4"[#i]$)
    arrow(mul + ".east", (3.3, y))
    arrow((4.9, y), add + ".west")
    arrow(add + ".east", (11.3, y))
  }
})

#let softmax-barrier() = cetz.canvas(length: 25pt, padding: .2, {
  stage(0, "input", muted)
  stage(3.2, "max", teal.edge)
  stage(9.7, "sub + exp2", amber.edge)
  stage(14, "sum", blue.edge)

  let pitch = 1.4
  let bottom = -3 * pitch
  let height = .96 - bottom
  cell(3.2, bottom / 2, 3.4, height, $m = max_i x_i$, teal, name: "max")
  cell(14, bottom / 2, 2.8, height, $ell = sum_i p_i$, blue)

  // Only the final scalar crosses the barrier and fans out to all four rows.
  sync-boundary(5.9, "barrier", bottom)
  let fork = 6.9
  line("max.east", (fork, bottom / 2), stroke: .8pt + muted)
  line((fork, 0), (fork, bottom), stroke: .8pt + muted)
  for i in range(1, 5) {
    let y = -(i - 1) * pitch
    let exp = "exp-" + str(i)
    label(0, y, $x_#i$, size: 14pt)
    arrow((.46, y), (1.5, y))
    cell(9.7, y, 3.6, .96, $p_#i = e^(x_#i - m)$, amber, size: 13pt, name: exp)
    arrow((fork, y), exp + ".west")
    arrow(exp + ".east", (12.6, y))
  }
})

#let head-wise-softmax() = cetz.canvas(length: 25pt, padding: .2, {
  let pitch = 1.4
  let bottom = -(heads.len() - 1) * pitch
  let positions = range(scores.first().len()).map(i => 1.4 + i * .68)
  stage(0, "lane", muted)
  for (i, x) in positions.enumerate() {
    stage(x, $t_#(i + 1)$, muted)
  }
  stage(5.8, "vfmax.vv", teal.edge)
  sync-boundary(8.1, "lockstep", bottom)
  stage(11.4, "sub + exp2", amber.edge)
  sync-boundary(14.7, "lockstep", bottom)
  stage(17.4, "vfadd.vv", blue.edge)

  for (i, (head, row)) in heads.zip(scores).enumerate() {
    let y = -i * pitch
    label(0, y, strong[Head #head], color: muted)
    for (x, score) in positions.zip(row) {
      label(x, y, str(score), size: 14pt)
    }

    let maximum = "max-" + head
    let exp = "exp-" + head
    let total = "sum-" + head
    cell(5.8, y, 2.4, .96, $m_#head = #calc.max(..row)$, teal, name: maximum)
    cell(11.4, y, 4.4, .96, $p_(#head,t) = e^(x_(#head,t) - m_#head)$, amber, size: 13pt, name: exp)
    cell(17.4, y, 3.2, .96, $ell_#head = sum_t p_(#head,t)$, blue, name: total)
    arrow((positions.last() + .32, y), maximum + ".west")
    arrow(maximum + ".east", exp + ".west")
    arrow(exp + ".east", total + ".west")
  }
})

// Compare ALU and SFU occupancy across three execution schedules for 4 heads.
#let schedules() = cetz.canvas(length: 24pt, padding: .15, {
  let draw-grid(y, title, slots) = {
    label(0, y + 1.52, strong(title), anchor: "west", size: 13.5pt)
    label(-.35, y, [*ALU*], anchor: "east")
    label(-.35, y - 1.12, [*SFU*], anchor: "east")
    for i in range(slots + 1) {
      line((i, y + .52), (i, y - 1.64), stroke: .5pt + rule)
      label(i, y + .85, str(i), color: muted, size: 10.5pt)
    }
  }

  let plot-heads(y, title, starts) = {
    let slots = starts.last().last() + 1
    draw-grid(y, title, slots)
    for (head, (m, e, s)) in heads.zip(starts) {
      cell(m + .5, y, .94, .92, $M_#head$, teal, size: 12pt)
      cell(e + 1, y - 1.12, 1.94, .92, $E_#head$, amber, size: 13pt)
      cell(s + .5, y, .94, .92, $S_#head$, blue, size: 12pt)
    }
  }

  plot-heads(0, "Seq-wise (in-order)", ((0, 1, 3), (4, 5, 7), (8, 9, 11), (12, 13, 15)))

  draw-grid(-4.2, "Head-wise (in-order)", 16)
  cell(2, -4.2, 3.94, .92, $M_("A–D")$, teal, size: 13pt)
  cell(8, -5.32, 7.94, .92, $E_("A–D")$, amber, size: 13pt)
  cell(14, -4.2, 3.94, .92, $S_("A–D")$, blue, size: 13pt)

  plot-heads(-8.4, "Interleaved (SIMT / OoO / SMT)", ((0, 1, 3), (1, 3, 5), (4, 5, 7), (6, 7, 9)))
})

// A snapshot during E_A. Only M_B is being issued in this diagram.
#let thread-scheduling(title, scheduler, draw-source) = cetz.canvas(length: 26pt, padding: .2, {
  let a = -2.05
  let b = 2.05
  label(0, 2.95, strong(title), size: 15pt)
  draw-source(a, 1)
  draw-source(b, 2)
  cell(a, 0, 3.7, 1.08, [$S_A$ waits for $E_A$], coral)
  cell(b, 0, 3.7, 1.08, [$M_B$ ready], teal)

  // The blocked consumer cannot enter issue while its producer is running.
  line((a, -.54), (a, -1.12), stroke: .9pt + coral.edge)
  line((a - .18, -1.12), (a + .18, -1.12), stroke: 1.4pt + coral.edge)
  arrow((b, -.54), (b, -1.56))
  cell(0, -2.06, 7.8, 1, strong(scheduler), neutral)
  arrow((b, -2.56), (b, -3.58))
  label(a, -3.08, [Already running], color: amber.edge, size: 11pt)
  label(b + .22, -3.08, [Issue], color: teal.edge, anchor: "west", size: 11pt)
  cell(a, -4.12, 3.7, 1.08, [*SFU* $quad E_A$], amber, size: 13pt)
  cell(b, -4.12, 3.7, 1.08, [*ALU* $quad M_B$], teal, size: 13pt)
})

#let simt-scheduling() = thread-scheduling("SIMT · GPU", "Warp scheduler", (x, i) => {
  label(x, 1.98, strong[Warp #i], color: muted)
  for (dx, tid) in ((-1.42, 0), (-.42, 1), (1.42, 31)) {
    cell(x + dx, 1.14, .86, .72, $T_#tid$, neutral, size: 11pt)
  }
  label(x + .5, 1.14, $dots.c$, color: muted)
})

#let smt-scheduling() = thread-scheduling("SMT + SIMD · CPU", "Shared issue logic", (x, i) => {
  label(x, 1.98, strong[HW thread #i], color: muted)
  cell(x, 1.14, 3.7, .72, [SIMD stream #i], neutral, size: 11pt)
})

#let ooo-windows() = cetz.canvas(length: 24pt, padding: .2, {
  label(0, 1.96, strong[Program order], color: muted, anchor: "west")
  arrow((3.7, 1.96), (12.45, 1.96))
  label(15.65, 1.96, strong[ALU], color: muted, size: 13pt)

  for (y, wide) in ((0, false), (-3.35, true)) {
    let edge = if wide { teal.edge } else { coral.edge }
    let limit = if wide { 12.55 } else { 8.95 }
    label(0, y + 1.15, if wide { [*Large window*] } else { [*Small window*] },
      color: edge, anchor: "west", size: 13pt)
    rect((0, y - .78), (limit, y + .78), radius: .16,
      stroke: (paint: edge, thickness: 1pt, dash: "dashed"))
    cell(1.95, y, 3.3, 1.03, [$E_A$ on SFU], amber)
    label(4.5, y, $dots.c$, color: muted, size: 15pt)
    cell(7, y, 3.25, 1.03, [$S_A$ waits], coral)
    cell(10.75, y, 3, 1.03, $M_B$, if wide { teal } else { neutral }, size: 14pt)
    if wide {
      arrow((12.6, y), (14.15, y))
      cell(15.65, y, 3, 1.03, [Issue $M_B$], teal)
    } else {
      label(10.75, y - 1.05, [Outside window], size: 11pt, color: muted)
      cell(15.65, y, 3, 1.03, [*Idle*], coral)
    }
  }
})
