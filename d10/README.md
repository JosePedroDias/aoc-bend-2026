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

The Elves switch to *broadcast mode*: one instruction reaches every
robot of a region at once — each moves one step unless a crystal
blocks it (then it waits), and a robot on a shelter follows
instructions too, leaving when it can. The answer per region is the
fewest instructions landing every robot on its own shelter
simultaneously, and the regions' answers multiply again.

**The model.** The joint state is the tuple of the robots' positions
— one `Char` each, spelled in robot order. Every instruction moves
it deterministically (the components are sealed, so robots never
meet). A plain breadth-first walk over joint states would find the
answer, but a twelve-robot region's joint space is far too large to
walk whole — measured in Python, the forward walk explodes past
millions of states at a fraction of the answer's depth.

So every first-visited state is **scored against the robots'
completion profiles**: per position, the bitmasks of the 0-, 1-, 2-
and 3-letter suffixes that drive it to its shelter (85 bits, six
`Char`s, built by simulating all 85 suffixes per cell). A state
whose AND-ed profile is nonzero completes in that many letters: a
candidate `depth + min-k`, always an achievable word — the prefix
that reached the state plus the common suffix. The answer is the
least candidate, and the walk stops once its depth reaches it
(deeper states can only answer deeper). The profiles carry exactly
the common-suffix constraint a bidirectional search would have
checked — the Python bidirectional run (forward 22 levels, backward
3) and the scored run agree on every region — without the backward
set's millions of states, and with no forks: the whole search is
linear walks, so the crit-bit sets and maps ride through it as
affine moves.

The statement's own trace is the model's fingerprint: in its
21-instruction word, a robot leaves its shelter at instruction 16
and returns — the search's state space must include departed
shelters, and the sample answers 21, 16 and 34 exactly (product
`11424`, verified by the run).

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
- **The answer** — `robots.sum` adds each region's walks, `answer.mul`
  multiplies each region's count into `Big` (four base-2^16 digits;
  every arithmetic step stays under 2^32), and `big.show` long-divides
  by ten into the decimal spelling. A region with no robot needs no
  instructions and never joins the product.

- **The broadcast search** — `step.at` is the broadcast's atom: one
  robot, one letter, walls consulted, waits resolved. The per-position
  profiles (`prof.*`) simulate all 85 suffixes of at most three
  letters and pack their hits into six mask chars; the joint-state
  walk (`bc.*`) moves whole states by walking their keys, and every
  fresh state's profiles are AND-ed (`bc.score`) to find the fewest
  common suffix — a candidate the walk's stop verdict closes on. The
  letter ladder (`bc.letter` through `bc.scored.join`) is all leaves:
  the frontier recursion is one def, so no cycle and no fork anywhere.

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
| `bend d10/run.bend` (interpreted, the sample) | 0.4 s | 240 MB |
| `bend d10/run.bend d10/input.txt` (interpreted) | hours — use the binary | — |
| `./d10/run d10/input.txt` (compiled) | see below | — |
| `bend d10/PROOF.bend` (the gate, 20 laws) | 25 s | 350 MB |

The part-2 searches are reduction-heavy: the real input's five
regions walk millions of joint states (the twelve-robot region
alone), which the interpreter has no appetite for — the compiled
binary is the real-input path.

## Files

- `run.bend` — the parse, the region, the walk, `Big`, part 1, and the
  broadcast search (profiles, joint-state walk) for part 2
- `LAWS.bend` / `PROOF.bend` — the gate: twenty laws over the
  statement's three regions (each shown alone in the statement, so
  each is its own literal), the statement's own robot walks, and
  synthetic expanses — the split regions, the summed robots, the wall
  detour, the digit order, the robotless region, and the broadcast's
  own semantics (lockstep, waiting, the lone robot, the empty
  expanse). The part-2 region laws live with the run by design (see
  the LAWS header): one completion profile costs the normalizer
  about a second per cell, and a region search minutes.
- `sample.txt` — the statement's three-region expanse (products
  48384 and 11424)

## Commands

```sh
bend d10/PROOF.bend                      # the day's gate: twenty laws, 25 s
bend d10/run.bend                        # the sample expanse (48384, 11424)
./d10/run d10/input.txt                  # the real input (compiled - part 2's
                                         # searches want the native runtime)
```
