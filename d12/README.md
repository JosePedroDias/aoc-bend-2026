# Unfathomable Workshop

The full statement of [Advent of Code 2026, day 12](https://adventofcode.com/2026/day/12),
as published. The statement's four-room book is stored verbatim beside
this file (`sample.txt`), its two published answers are the day's run
(`bend d12/run.bend` answers the 40 of zero expansions and the
19472200 of the full workshop on the sample), and the gate
(`bend d12/PROOF.bend`) checks the fast, effectful subset: a synthetic
fractal cross walked by its own closed form, the count's arithmetic,
and the doors' geometry.

## The machine

The input is a book of rooms, each with two diagrams of one shared
width `G`: a **recursive** one (a `G×G` grid of room names — the room
built out of other rooms) and a **mundane** one (a `G×G` grid of `#`
and `.` — the room as a floor plan). The workshop is room `T` built
recursively: its diagram's every name replaced by that room's
diagram, eight times over, then every remaining name deployed
mundanely — a `G¹⁰×G¹⁰` floor plan. The answer is the fewest steps
from any floor cell of the leftmost column to any floor cell of the
rightmost column, moving orthogonally.

Every mundane room has exactly one opening per outer wall, always at
the wall's middle cell — the whole day hangs on that guarantee.

## The plan: never built

`G¹⁰` is past any buildable size, and it never needs to be built.
Since every wall's only opening is its middle cell, two adjacent
rooms share exactly one door — their facing middles — and so do two
adjacent *blocks* of rooms, at every scale: a block's border is its
edge sub-blocks' borders, and its edge middle is the edge sub-block's
own middle door. Every room, and every block, is then a four-port
gadget, and the day is a table walk:

- **`D(0, x)[s][t]`** — the fewest steps between side `s`'s and side
  `t`'s middle door *inside* room `x`'s mundane diagram: a breadth-first
  search from each of the four doors, layer by layer, each layer's
  portal hits recorded at their depth.
- **`D(k+1, x)[s][t]`** — the same for room `x` expanded one more
  time: Dijkstra over `x`'s recursive diagram as a `G×G` arrangement,
  each cell contracted to the 4×4 `D(k, cell)`. The arrangement's
  nodes are the cells' four doors (`cell*4 + side`); an edge *within*
  a cell weighs `D(k, cell)[s][t]`, a *crossing* between adjacent
  cells weighs 1 (two facing doors, one step apart), and the four
  portal nodes — the arrangement's own middles — are the targets.
- The workshop itself is `D(9, T)` (nine name lookups deep: the eight
  expansions plus the mundane deployment), and the answer is
  `D(9, T)[W][E]` — the entry points are forced, since the only
  openings on the map's left and right edges are middle cells, the
  block's own `W` and `E` doors.

The statement's own numbers check the contraction end to end: the
zero-expansion workshop is `D(1, T)` and walks 40 on the sample, the
full one walks 19472200, and both are the day's run.

Distances pass `U32` past its reach, so they ride in the same
two's-complement `Big` d11 built (two base-2³² digits), trimmed to
what a distance needs: the add, the unsigned compare (distances never
go negative — no sign bit this time), and the decimal spelling.

## Part 2: the story's end

The statement's second half has no question — the workshop's tour
simply ends — so the day has one answer, and `part2` answers `part1`.

## The wall — two bugs that cancel only at the sample's width

The first port of the parse shipped **two** wrongs. The group walk
consumed its header from the line marker but its rows from the
marker's tail, desyncing by one line per step — the walk built one
"room" per *line*, 44 of them for the 4-room sample. And the name
table seated *every* line's seventh character, not just headers' —
a line-indexed table. The two wrongs cancelled perfectly: a room `X`
whose header sits at line `L` got built at walk step `L`, so after the
bag's final turn it sat at room index `L` — exactly what the
line-indexed table answered for its name. Self-consistent, and every
answer came out right.

On the sample, at least. At `G = 5` a diagram row is five characters
long, so a row's "seventh character" doesn't exist and only headers
ever seated real names. The real book's rows are wider than that:
there every diagram row's seventh character *is* a room name, and
each row clobbered the table, seating that name at its own line
index — the subs pointed at wrong rooms, the in-block edges read as
infinity, and every level answered the seam. The answers had been
right all along; only the real input disagreed.

**The lesson, now this folder's: a pair of bugs that cancel at the
sample's own width still disagrees with the input — probe the tables,
not just the answers.** The run's `part 1` saying infinity while the
sample said 19472200 localized nothing by itself; what pinned it was
printing the machinery's own state — the name table (`t=11, 9=22,
2=33`), the first room's subs, the room *count* (44, not 4) — and
diffing every level's `T[W][E]` against a Python oracle of the same
contraction. The fix is a deliberate parse: a fuelled loop that walks
the group's own remaining lines (one room per group), and a
header-only name table seated in room order.

## The build

`run.bend` holds the count, the parse, the two machines, and the
answers:

- **The parse** — the text walked char by char into lines (the
  tail-recursive shape), the group walk a fuelled loop over the
  state `(remaining lines, rooms bag)`: each step splits a group's
  `G` recursive rows and `G` mundane rows, builds the room (the
  recursive rows resolved to indices through the name table, the
  mundane rows folded into the set of open cells at `p = r·G+c`), and
  conses it; the names come from the headers only (`Room "X":`,
  the name at index 6), seated in room order. The grid width is the
  second line's own length.
- **D0** — one breadth-first machine per room per source door
  (`BSt`/`BPhase`): a layer expanded, its portal cells recorded at
  their depth, the fresh cells the new frontier — every verdict rides
  in the phase's constructor, the machine stops at its done phase,
  and the fuel is a wide-open safety bound.
- **The level step** — the arrangement's adjacency built cell by
  cell (each node's out-edges: up to three in-block weights and one
  crossing), a pairing heap of `(distance, node)` ordered by `Big`,
  and one Dijkstra machine per source door (`DSt`/`DPhase`): a pop, a
  staleness check against the settled set, a target's distance
  recorded, each edge relaxed in its own step.
- **The answers** — `part.n(k)` walks `k+1` levels up from the
  mundane tables and reads `T`'s `W`-to-`E` slot: `part0` is the
  zero-expansion warmup (`k=0`), `part1` the day (`k=8`), `part2` the
  story's echo of `part1`.

The whole walk is table lookups and small machines; the depth is
loop-unrolled in `levels.go`, each level one pass over the book, so
nothing about it wants cores (the level step's own four Dijkstras do
fork wide on the compiled lane, and the day's work is tiny beside its
fuel's safety margins).

## The gate

Fifteen laws. The pipeline's: a synthetic three-by-three cross — one
room, its recursive diagram itself, its mundane diagram a plus sign —
whose distance recurrence `d(k+1) = 3d(k) + 2` answers 8 at zero
expansions, the closed form `3² − 1` checked against the whole chain
(parse, mundane BFS, one level's Dijkstra, the lookup). The count's:
the carry across the 2³² seam, the high digits' sum, the compare
reading the high digit first, the low digit breaking ties, equality
holding below nobody, the seam's own infinity verdict, and the
spellings of zero, the seam and a count past `U32`. The geometry's:
the four doors at their middles, at the sample's own `G = 5`. And the
tables': the key packing `room·16 + s·4 + t`.

The statement's own walkthroughs — the 40 and the 19472200 — are the
day's **run**, not its gate: the checker's normalizer runs this
pipeline hundreds of times slower than the runtime (the one-level
cross law alone costs ~20 s in the gate, the nine-level one ~3 min),
so the gate caps the depth and `bend d12/run.bend` answers both
published numbers instead (d05 set the pattern, its closure law
moved to the run).

## Time and memory, measured

The day as shipped, peak resident set size in brackets — the
interpreted runs carry the JS lane's own runtime, the compiled binary
is the program alone:

| run call | wall | peak memory |
|---|---|---|
| `bend d12/run.bend` (interpreted, the sample) | 0.3 s | ~300 MB |
| `bend d12/run.bend d12/input.txt` (interpreted) | 17 s | ~630 MB |
| `./d12/run d12/input.txt` (compiled) | 4.5 s | ~4 MB |
| `bend d12/PROOF.bend` (the gate, 15 laws) | 22 s | ~360 MB |

## Files

- `run.bend` — the count, the parse, the D0 and Dijkstra machines,
  the level step, and the answers
- `LAWS.bend` / `PROOF.bend` — the gate: fifteen laws over the
  synthetic cross, the count's arithmetic, the doors' geometry and
  the key packing
- `sample.txt` — the statement's book of rooms, verbatim

## Commands

```sh
bend d12/PROOF.bend                      # the day's gate: fifteen laws
bend d12/run.bend                        # the statement's sample (40, 19472200)
bend d12/run.bend d12/input.txt          # the real book
bend d12/run.bend -o d12/run            # the compiled binary
```
