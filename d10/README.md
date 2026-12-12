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
meet), so the answer is the goal state's own breadth-first depth.
Two drafts walked that depth whole — the first scored states against
per-position completion profiles (deleted: measured, they saved no
states), the second spelled plain forward BFS with parallel calls
(built and measured: ~80 minutes compiled, the dominant region
visits tens of millions of states). The shipped search is A*: each
robot's own BFS distance to its shelter is precomputed into one
shared array (a slice per robot — the components are tiny), and a
state's lower bound is the *farthest* robot's own distance —
admissible, since one instruction moves each robot at most one step
of its own distance. A* expands only what the bound leaves within
the answer, and the bound itself orders the queue: a step raises g by
one and moves h by at most one, so f never falls and the priority
queue is a ring of three buckets. Measured in Python on the real
input, the dominant region collapses from tens of millions of states
to tens of thousands — same answers region by region — and the
compiled run answers in seconds (PARALLEL.md has the whole history
and the numbers).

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
  bend guide pitfalls, runtime rule 6). A newline ends the line, an empty one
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
  robot, one letter, walls consulted, waits resolved. The joint-state
  search (`bc.*`) is A* over one ring of three buckets: every robot's
  own distance to its shelter is precomputed into one shared array
  (`bc.dist.*`, a breadth-first walk per shelter, a slice per robot
  at d04's array pattern), every state's bound is the farthest
  robot's own distance (`bc.hval`), and because a step raises g by
  one and moves the bound by at most one, f never falls — the
  successor's bucket is cur, next or next2 (`bc.bucket`), the ring
  turning when cur empties. The goal is caught at push into the
  state's `best` field, pushes at or past `best` are suppressed
  (nothing there can beat it), and an empty ring answers `best`. The
  whole loop is one recursive def over verdict-carrying leaves — at
  tens of thousands of states a region needs no cores — with only
  the region searches still spelled as parallel calls. PARALLEL.md
  has the search's whole history, and `bend guide pitfalls` (runtime
  rule 5) the measured fork spellings that drove the second draft.

## Two bugs the laws were built to catch

- **The palindrome trap.** The first `big.show` reversed the digit
  list before printing — and the statement's sample product, `48384`,
  is a palindrome, so every law passed while the real input printed
  its digits backwards. The fix came with `two_regions_spell_ten`: a
  synthetic expanse answering `10`, which neither a reversed nor a
  zero-padded spelling can pass (bend guide pitfalls, runtime rule 9's spirit —
  prefer a law the bug cannot pass).
- **The expensive key.** The first draft keyed the sets by decimal
  spellings; the gate ran a minute and the profile blamed `U32.show`
  (a probe: 500 shows, 12 seconds). The single-`Char` key is the
  whole fix — same sets, same crit-bit paths, none of the divisions.

## Time and memory, measured

The day as shipped (peak resident set size in brackets — the
interpreted runs carry the JS lane's own runtime, the compiled binary
is the program alone). All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d10/run.bend` (interpreted, the sample) | 0.27 s | ~291 MB |
| `bend d10/run.bend d10/input.txt` (interpreted) | 19.4 s | ~697 MB |
| `./d10/run d10/input.txt` (compiled) | 1.33 s | ~66 MB |
| `bend d10/PROOF.bend` (the gate, 22 laws) | ~10 s | ~304 MB |

Part 2's A* is what makes the compiled run seconds: it expands only
what the per-robot distance bound leaves within the answer (the
forward-BFS drafts walked the joint space whole — ~80 minutes
compiled; PARALLEL.md has the tables).

## Files

- `run.bend` — the parse, the region, the walk, `Big`, part 1, and the
  A* broadcast search (the per-robot distance array, the three-bucket
  ring, the region parallel call, the solving word carried in every
  entry) for part 2. A second argument spells each region's word:
  `bend d10/run.bend d10/input.txt words`
- `viz.bend` — the broadcast animated: per region, the word replayed
  into one PPM per step under the input's own folder
  (`d10/sample/r1/0000.ppm`…), the robots red on the ice, the
  shelters warm; ffmpeg reads P3 natively (see the file's header for
  the gif and mp4 lines)
- `PARALLEL.md` — the search's design history: the scored draft, the
  parallel forward BFS (with the fork-spelling lesson), and the A*
  that superseded both, all measured
- `LAWS.bend` / `PROOF.bend` — the gate: twenty-two laws over the
  statement's three regions (each shown alone in the statement, so
  each is its own literal), the statement's own robot walks, and
  synthetic expanses — the split regions, the summed robots, the wall
  detour, the digit order, the robotless region, and the broadcast's
  own semantics (lockstep, waiting, the lone robot, the empty
  expanse) and the word's own spelling (the lockstep R, the lone
  robot's walk spelled). The part-2 region laws live with the run by
  design (see
  the LAWS header): a region search walks thousands of states and the
  normalizer pays every reduction.
- `sample.txt` — the statement's three-region expanse (products
  48384 and 11424)

## Commands

```sh
bend d10/PROOF.bend                      # the day's gate: twenty-two laws, 10 s
bend d10/run.bend                        # the sample expanse (48384, 11424)
./d10/run d10/input.txt                  # the real input (compiled): seconds
./d10/run d10/input.txt words            # the regions' solving words
./d10/viz d10/input.txt                  # frames under d10/input/rN/, then:
ffmpeg -framerate 3 -i d10/input/r1/%04d.ppm -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 r1.gif
# all regions at once (each frozen seated when its word ends): see
# viz.bend's header for the xstack line that composes d10/input/all.mp4
```
