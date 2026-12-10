# Icy Expanse

The full statement of [Advent of Code 2026, day 10](https://adventofcode.com/2026/day/10),
as published. The statement's sample expanse is stored verbatim beside
this file: `sample.txt` (three regions of walls, robots and shelters,
product `48384`). Every claim the statement makes — the region
counts, the three regions' instruction counts, the statement's own
robot walks, the product itself — is pinned as a law in `LAWS.bend`
and checked by this folder's gate (`bend d10/PROOF.bend`).

## The story

The train stops at a frozen lake where time crystals are harvested by
groups of robots. Each group's region is a grid of *paths* (`.`),
*crystals* (`#`), *robots* (`@`) and *shelters* (`S`); regions are
separated by blank lines. One instruction moves one robot one step;
robots may only stand on paths or shelters, and two robots may never
share a tile. Before harvesting, every robot must stand on a shelter
of its own; the answer is the product over the regions of each
region's fewest instructions.

## The model: every robot is sealed with its own shelter

The statement's own example is the tell: its robot walks are plain
shortest paths (`DDDDRRRR`, `RRRRDDDD`, `DDDDRRUURRDD`), with no
coordination anywhere. Checking the structure confirms it: on both
the statement's sample and the real input, the walls cut every region
into connected components that each hold exactly one robot and
exactly one shelter. So:

- **The robot-shelter matching is forced** — each robot's own shelter
  is its only reachable one.
- **Robots can never interact** — no robot can even reach another
  robot's corridor, so the statement's no-shared-tile rule changes
  nothing here (it reads like a setup for part 2).
- **A region's fewest instructions are the sum of its robots'
  shortest walks** — one breadth-first walk per robot, answered at the
  depth its shelter appears.

Two more structural facts ride along, both verified against the
sample and the real input: every region is walled to its borders (so
an off-edge step in the flat index wraps onto a wall cell — the walk
needs no bounds checks), and every region's instruction count stays
under 2^16 (the big product's multiply assumes it).

## --- Part Two ---

Not published yet — part 2 is a stub answering zero until the
statement is out. The gate covers part 1; the day will grow a part-2
section here once its claims exist.

## The build

`run.bend` holds the parse, the region, the walk, and the answer, all
gated:

- **The parse** — `regions.go` walks the text char by char,
  tail-recursively (Base's `String.split` recurses once per char, and
  a real expanse's text is deeper than the machine stack allows —
  guide/lessons.md, rule 16). A newline ends the line, an empty one
  ends the region; the regions come out as a bag, for the product
  never cares for the order.
- **The region** — each row's cells join crit-bit sets keyed by the
  flat index `y * width + x`. The keys are single `Char`s whose codes
  are the indices (`key.of`): Base's own `U32.show` spells decimal
  through a division per digit, and the proof normalizer pays for
  every one — measured, 500 shows cost 12 gate-seconds, and the first
  draft of this gate ran a minute on exactly that. Whole-index keys
  brought it to nine.
- **The walk** — a level-synchronous BFS in d06's `bfs.round` shape:
  one level per fuel, the state `(walls, (visited, (shelters, (next,
  best))))`, each set riding inside the verdict its own look answers
  and the read-only walls and shelters handed back beside the answer
  for the next robot. The walls are checked first, the visited set
  second, a fresh shelter marks the answer one deeper than the
  frontier.
- **The answer** — `robots.sum` adds each region's walks, `part1.mul`
  multiplies each region's count into `Big` (four base-2^16 digits;
  every arithmetic step stays under 2^32), and `big.show` long-divides
  by ten into the decimal spelling. A region with no robot needs no
  instructions and never joins the product.

## Two bugs the laws were built to catch

- **The palindrome trap.** The first `big.show` reversed the digit
  list before printing — and the statement's sample product, `48384`,
  is a palindrome, so every law passed while the real input printed
  its digits backwards. The fix came with `two_regions_spell_ten`: a
  synthetic expanse answering `10`, which neither a reversed nor a
  zero-padded spelling can pass (guide/lessons.md, rule 19's spirit —
  prefer a law the bug cannot pass).
- **The expensive key.** The first draft keyed the sets by decimal
  spellings; the gate ran a minute and the profile blamed `U32.show`
  (a probe: 500 shows, 12 seconds). The single-`Char` key is the
  whole fix — same sets, same crit-bit paths, none of the divisions.

## Time and memory, measured

The day as shipped (peak resident set size in brackets — the
interpreted runs carry the JS lane's own runtime, the compiled binary
is the program alone):

| run call | wall | peak memory |
|---|---|---|
| `bend d10/run.bend` (interpreted, the sample) | 0.3 s | 237 MB |
| `bend d10/run.bend d10/input.txt` (interpreted) | 0.3 s | 330 MB |
| `./d10/run d10/input.txt` (compiled) | 0.6 s wall, 0.01 s compute | 2 MB |
| `bend d10/PROOF.bend` (the gate, 15 laws) | 9.5 s | 345 MB |

## Files

- `run.bend` — the parse, the region, the walk, `Big`, part 1 (part 2
  stubbed until its statement is published)
- `LAWS.bend` / `PROOF.bend` — the gate: fifteen laws over the
  statement's three regions (each shown alone in the statement, so
  each is its own literal), the statement's own robot walks, and
  synthetic expanses beyond the statement — the split regions, the
  summed robots, the wall detour, the digit order, the robotless
  region, and the empty text
- `sample.txt` — the statement's three-region expanse (product
  48384)

## Commands

```sh
bend d10/PROOF.bend                      # the day's gate: fifteen laws, seconds
bend d10/run.bend                        # the sample expanse (48384)
bend d10/run.bend d10/input.txt          # the real input
```
