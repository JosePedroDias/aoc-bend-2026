# advent of code 2026 in bend

Trying to exercise and eventually learn some [Bend 2](https://bend-lang.com/).

I mainly guide the agent, both in structure and goals.
One relevant part of the project is to identify the language Base, document examples and pitfalls.

AOC has proven to be a good exercise space, with different days requiring deeper dives on different
facets of the language.

The code has been created with Opencode driving GLM 5.3.
Everything was developed with **bend 2.0.40** and re-checked on **2.0.41**.

## Structure

- `d01/`, `d02/`, ... - one folder per day. `run.bend` reads
  `sample.txt` by default and takes the puzzle input as an argument;
  the actual inputs `input.txt` are yours and gitignored - drop them in beside the
  samples. A day can keep its claims as laws beside it, proven by its
  own gate.
- `intros/` - one entry per day, `dNN.md`: the puzzle with the story's
  prose boiled off - rules, both parts, a worked example verified against
  the day's laws - so the challenge can be re-coded without re-reading
  the original.
- `draw/` - the drawing library and its exercisers. `draw/draw.bend` is
  a pure 2D library over Base's `Image` quadtree: every primitive is an
  `Image -> Image` function, no effects. May present on a window and/or save to PPM file. Super crude, without antialiasing. In OSX, bundled `sips` utility can convert PPMs to PNGs: `sips -s format png input.ppm --out output.png`
- The language reference lives in the bend repo's guides now: `bend guide`
  for the tour, `bend guide io` and `bend guide pitfalls` for the two notes
  this project contributed upstream
  ([bendlang/bend#2400](https://github.com/bendlang/bend/pull/2400)) — the
  IO surface's shapes and the checker's refusals with its real messages.
  What stays local is `guide/zed_highlight.md` (Zed editor setup).
- `helpers.bend` - common functions I'll use on multiple days.
- `lib/` - shared modules with their own laws and gate (`bend lib/PROOF.bend`).
  `big.bend` is a 64-bit integer as two U32 words - unsigned and signed
  (two's complement) compares, the schoolbook mul, decimal parse and
  spelling, an infinity sentinel - distilled from d08, d10, d11 and
  d12, which had each hand-rolled their own. `text.bend` is the
  tail-recursive text-to-lines walk (Base's String.split overflows the
  machine stack past ~20 KB), answering in order or as a back-to-front
  bag with the empty lines dropped - distilled from d06, d07, d08, d11
  and d12. `grid.bend` is a text grid's width and cell count, and the
  depth of the power-of-two Array that holds it whole - distilled from
  d03, d04, d09 and d10 (d04's own comment already called its copy
  "d03's"). `bfs.bend` is the breadth-first closure as one skeleton -
  the frontier expanded one level a step, the fresh finds kept one
  deeper, an empty frontier the fixpoint - with the state, the ladder
  and the answer read travelling as ~ templates; d06's bfs.round runs
  on it, seven laws pin a toy multi-source chain.


## Commands

```sh
bend d01/PROOF.bend                  # day 1's own gate
#... (per day)
bend draw/PROOF.bend                 # the drawing library's gate

bend d01/run.bend                    # run the daily sample interpreted (via bun)
bend d01/run.bend d01/input.txt      # pass the actual challenge interpreted
bend d01/run.bend -o d01/run         # compile solution to C
d01/run                              # run the daily sample in C
d01/run d01/input.txt                # run the actual challenge in C
#... (per day)
```
