# Peaceful Parlor

The full statement of [Advent of Code 2026, day 9](https://adventofcode.com/2026/day/9),
as published. The statement's sample boards are stored verbatim beside this
file, each `*a.txt` a damaged board and its `*b.txt` the statement's own
published deduction of it: `sample6x6a/b.txt` (the walkthrough board,
print time `290521`), `sample10x10a/b.txt` (the larger board, `1853455`),
plus the tiny `F-7 / |#| / L-J` board (`50104`) inlined in the statement.
Every claim the statement makes is pinned as a law in `LAWS.bend` and
checked by this folder's gate (`bend d09/PROOF.bend`), beside synthetic
probes beyond the statement: the degenerate boards, the blocked arm, the
closed loop, the score's own arithmetic, and - since the port landed -
the repair itself.

## The story

The soft serve machine's mainboard is a grid; something damaged most of
the traces. `#` obstructs (no trace passes through), `.` is a damaged
trace, and the six trace shapes each connect exactly two of their four
neighbors:

- `|` above+below, `-` left+right,
- `F` below+right, `7` below+left, `L` above+right, `J` above+left.

Traces always connect in exactly two directions (no T-junctions), so a
damaged trace's shape can often be deduced: a direction may connect when
the neighbor is neither an obstruction (the off-board frame is built of
them) nor a trace pointing elsewhere, and is forced when a known trace
points back. A cell whose valid and forced directions admit exactly one
of the six shapes takes it, and the sweeps repeat until a full pass
deduces nothing.

## The score

Each trace costs its base microseconds (`|` 2, `-` 3, `F` 5, `7` 7,
`L` 11, `J` 13) times its position factor: `1 + tiles-above +
1000*tiles-left`, 0-indexed. The answer is the sum over every trace
known or deduced; obstructions and left-over damaged traces cost
nothing. The real board's total is past a U32, so the run's sum is a
decimal pair (billions, rest below a billion) carried by hand: every
product fits a U32 with room to spare, and the low limb's carry crosses
at a billion - one pick, one subtraction.

## The build

`run.bend` holds the parse, the deduction sweeps, and the score:

- **The board** — one flat `Array<U32>` of direction masks (up 1, down 2,
  left 4, right 8), framed by a ring of obstructions so every real cell
  has all four neighbors present; the masks double as the six shapes.
- **The deduction** — one pass walks every cell: a damaged cell folds its
  four neighbors into the valid and forced masks, the shapes fold to the
  unique one that fits (covers every forced direction, reaches only
  valid ones), and the sweeps repeat until a pass changes nothing.
- **The score** — part 1's walk times every cell into the decimal pair.

## Part 2: the repair search - the port that fought back

The solver was built as a python prototype first (same algorithm,
same answers on every board) beside an independent repair checker
(every repair a single closed cycle, its print time recomputed from
scratch); neither ships here - both are retired, their answers
frozen into the gate's four repair laws. The Bend port is
`run.bend`'s `p2.*` bank, complete and answering the prototype's
own numbers - but porting it was a real struggle, and this section
tells it straight: the bank as built, then the three walls it took,
in the order they were hit.

- **The record walk** `p2.rec.*` - an unrolled four-direction chain
  like `p2.state.*`, reading the four neighbors of one free cell: a
  fixed neighbor pointing back sets the forced bit, a damaged one the
  candidate bit (plain arithmetic - `Bool.pick` on constants, no
  branching), ending in `Fr{k, f, cm, b}` with
  `b = 2 - popcount(f)`.
- **The records fold** `p2.recs.*` - the cells walked from `pc - 1`
  down to 0, each free cell's record built and consed (the list ends
  ascending, the prototype's scan order), its forced-direction unions
  run inline (the `f` bits), so no separate free-init family.
- **The obstruction count** `p2.obs.*` - a fold over the cells counting
  `mask != 15`: the initial `comps`.
- **The fixed-init fold** `p2.fx.*` - the fixed cells (`mask` not 0
  and not 15) unioned along their own mask bits, one unrolled def pair
  per direction; the union's legality dropped (a cycle merge is a
  no-op on `comps`). Obstructions and free cells skip by the mask
  checks. No frame check: a fixed trace pointing off-board would make
  the board unsolvable, and the real board solves.
- **The completion** `p2.done.*` - `comps == 1` checked, then the free
  cells rebuilt (forced bit union the picked candidates, read from
  `st`) into a fresh `deduce.board(s)`, the whole padded board scored
  with part 1's own `score.go`, answered `Some`.
- **The search** `p2.solve` -> `p2.solve.passed` -> dispatch on
  `p2.verdict(acc)`: 1 loops another pass, 2 branches, 3 completes, a
  dead job or a failed answer popping the stack. The branch edge comes
  from the stalling pass itself: the fold records the first unfinished
  cell and its first unknown candidate, so no separate finder walk.

**Wall one - the plan's own dispatch does not typecheck.** The
designed search (`p2.solve` -> `p2.solve.passed` -> dispatch, the
branch's two sub-searches each recursing) is a call cycle, and the
checker forbids a def calling anything defined below it: the branch
cannot call back up. The shape that passes is ONE self-recursive
driver over a worklist, `p2.solve` itself, its results crossing def
boundaries as arguments: a `Job` a step (`Run`: the state arrays, the
branch edge a stalling pass remembered, the mode; `Fin`: a finished
answer come back for inspection; `Both`: a branch's two sides ferried
to the driver's own scrutinee), a `Next` the pending stack - the ban
sides pushed under the pick sides, the pick-first order the
prototype's depth-first search kept. `p2.setup.*` builds the state
(the count, the records, the definite-edge unions) and hands the
driver its first job. And within every family the defs sit in call
order, entry def last - the port's very first run died on a family
written entry first, `a def whose body is implemented before the def
is used`.

**Wall two - the arrays cannot be printed.** The port answered 525864
on the 6x6 where the prototype answers 662985, and Bend offered no
straight way to see why: a do-block takes no match, `+` exists only
on Data, a computed pair cannot be a scrutinee - even a dump of the
state arrays has to thread through helper defs in call order. The
debugging happened in a Python transliteration of the port's exact
data flow (the same scan order, the same tuples, per-branch clones;
scratch, never committed), diffed pass by pass against the prototype
- and the transliteration answered RIGHT, so the flow was sound and
the bug sat in the port's own folds. A scratch def then exposed the
port's own stages: the init records, the component counts, the pass
verdicts, the first branch edge and its legality - every one matching
the prototype. The divergence hid at the completion.

**Wall three - the bug itself.** `p2.eid`'s left case first answered
`2k-1` - the LEFT NEIGHBOR'S DOWN edge, a slot that aliases its
records - where the left edge is the left neighbor's RIGHT edge,
`2k-2`. Every direction else was right, so init, passes and branches
all agreed with the prototype while the wrong slots quietly swapped
left candidates with neighboring down edges; only the completion's
mask reads showed it - the planted shapes grew or lost their left
bits. The test that found it: plant the prototype's own picked edges
through the port's own `p2.done.cell` and diff the masks cell by
cell. The fix is one character, `-1` to `-2`.

**The design change that killed the replay plan:** `Array.clone` is
cheap (measured: under 5 microseconds at depth 15, a get/set under
0.1) and answers `(original, copy)`, so the branch point clones each
state array once - the copy takes the pick, the original the ban.
No choice lists, no per-node parse, no snapshot rebuilds. The masks
never ride the search at all: they are constant, so the completion
re-deduces from the text (`deduce.board(+s)`) - one extra sweep,
once, at the single completing leaf. The driver's fuel is 16384n jobs
(a ceiling measured over the prototype's own search profile with
margin), the pass walk's fuel 32768n (a ceiling over the free list).

**The checker rules this port pinned down** (all probed this
session): a five-scrutinee match parses; `List<&2, Fr>` inside a flat
`&` tuple type wants parens (`& (List<&2, Fr>) &`); a computed pair
(e.g. `Array.clone`'s) cannot be a scrutinee and must cross a def
boundary as an argument; `+` exists only on Data (arrays bind affine -
the clone design exists because of this); and `+` binders inside a
tuple pattern are treacherous - part 1 commits a lone `case (a, +n):`,
but the scan's eight-field pattern with four `+` binders failed with
`an annotated term (cannot infer)` pointing at base's `Pair`, and
plain binders (each value read once) fixed it. The scan's tuple
patterns are all plain now: `case (st, picked, parent, comps, free,
acc, k0, d0)`.

**Verification for the port**: `part2` answers `Score{0, 662985}`
on the 6x6, `Score{0, 2663193}` on the 10x10, `Score{0, 50104}` on
the tiny 3x3 (already one loop, no free cells), and `Score{0, 20060}`
on the 2x2 - the same numbers the python prototype answered and its
independent repair checker confirmed (every repair a single closed
cycle, its time recomputed from scratch), and since the port landed
the same numbers the gate pins: four repair laws over the statement's
boards, each running the whole bank. The real input answers the
prototype's number (never committed), interpreted in 1.5 s, compiled
in 0.8 s.

## The picture

`viz.bend` draws the boards the answers measure - the statement's
glyphs as actual pipes: `-` a horizontal segment, `|` vertical, `F`
down-to-right, `7` down-to-left, `L` up-to-right, `J` up-to-left.
One PPM per part: `viz1` the board part 1 measures (its sweep's
deduction - the damaged traces that survive score nothing, drawn as
small warm dots), `viz2` the board part 2 measures (the repair -
every trace a pipe, together one single closed loop). Each cell
strokes its two connections from its own center to its own edge
midpoints, so adjacent cells' halves join at the shared edge into
continuous pipes and no stroke ever crosses into a neighbor - the
dots stay clean. Obstructions are solid slate blocks. The canvas
scales to the board: 48 pixels a cell on the statement's samples,
5 on the real 140×140 mainboard, rounded up to a power of two for
the quadtree. The caption over each board is its own answer, in
microseconds - the picture is what the number counts.

The search runs here a second time: run.bend's own driver answers
the score, and its `Job` ferries a `Maybe<&2, Score>` - a board cannot
ride it - so viz's driver is its own worklist (`VJ`/`VN`, a `VFin`
carrying the repaired board) over the same imported machinery: the
records, the folds, the union-find, the pick and ban chains, the
pass driver are all run.bend's own defs, and the arrays ride the
pairs their operations answer, so nothing is deduced or cloned that
need not be. `sips -s format png` turns the PPMs into viewable
PNGs (the repo ignores both).

| run call | wall | peak memory |
|---|---|---|
| `bend d09/viz.bend` (interpreted, the 6×6) | 0.5 s | ~420 MB |
| `bend d09/viz.bend d09/input.txt` (interpreted) | 2.1 s | ~1.3 GB |
| `./d09/viz d09/input.txt` (compiled) | 1.2 s | 122 MB |

## Time and memory, measured

The day as shipped (both parts), peak resident set size in brackets -
the interpreted runs carry the JS lane's own runtime, the compiled binary
is the program alone. All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d09/run.bend` (interpreted, the 6×6) | 0.21 s | ~165 MB |
| `bend d09/run.bend d09/input.txt` (interpreted) | 1.44 s | ~754 MB |
| `./d09/run d09/input.txt` (compiled) | 0.28 s | ~114 MB |
| `bend d09/PROOF.bend` (the gate, 32 laws) | ~47 s | ~304 MB |

## Files

- `run.bend` — the parse, part 1's deduction, the score, and both
  parts (part 2 the repair search, see above)
- `viz.bend` — the boards the answers measure, drawn as the
  statement's glyphs (see "The picture")
- `LAWS.bend` / `PROOF.bend` — the gate: thirty-two laws over the
  statement's boards and totals, the statement's 26×3 position-factor
  example, the synthetic probes, the score's own arithmetic, and the
  repair itself - part 2 pinned over the statement's boards
- `sample6x6a/b.txt`, `sample10x10a/b.txt` — the statement's boards,
  each damaged board beside its published deduction

## Commands

```sh
bend d09/PROOF.bend                      # the day's gate: thirty-two laws
bend d09/run.bend                        # the 6×6 walkthrough board (290521)
bend d09/run.bend d09/sample10x10a.txt   # the 10×10 board (1853455)
bend d09/run.bend d09/input.txt          # the real mainboard
bend d09/viz.bend                        # the 6×6 measured, drawn -> viz1/viz2.ppm
bend d09/viz.bend d09/input.txt          # the real mainboard measured, drawn
sips -s format png d09/viz1.ppm --out d09/viz1.png   # the PPMs as PNGs
```