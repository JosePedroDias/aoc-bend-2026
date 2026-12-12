# Obscured Airfield

The full statement of [Advent of Code 2026, day 6](https://adventofcode.com/2026/day/6),
as published. The statement's sample manual is stored verbatim beside
this file: `sample.txt` (the seven-line manual the statement unfolds
into a 3×3 grid, middle light `6`). Every claim the statement makes —
the wire count, the corner degrees, the distances, the middle itself —
is pinned as a law in `LAWS.bend` and checked by this folder's gate
(`bend d06/PROOF.bend`).

## The story

Visibility on the airfield is zero, and the Elves are installing a new
lighting system: a *large, square grid of lights*, each light wired to
its orthogonally adjacent lights. The instruction manual (the puzzle
input) is one line per light — its id, a dash, and the ids of the
lights it is wired to. Part 1 asks for the id of the light *exactly in
the middle of the grid*; the statement's sample answers `6`.

## The model: the middle is the farthest from the nearest corner

A grid's shape is entirely in its degree histogram: corners have
degree 2, edge lights 3, interior lights 4. So:

- **The four corners are exactly the degree-two lights** (`corners.of`
  folds the wire list into a degree map and keeps the degree-two ids).
- **The middle light is the one farthest from its NEAREST corner.**
  Near every other light some corner sits closer than the half-side;
  only the middle is a full half-side from all four at once. A
  multi-source breadth-first walk out of the four corners (`bfs.*`)
  computes every light's distance to its nearest corner, and the
  deepest light of the walk (`far.*`) is the middle.

Part 1 is one statement: `part1(s) = far(dists.of(s))`.

## --- Part Two ---

The Elves must orient the grid: lights 1, 2 and 3 are pinned at
(47,30), (29,59) and (56,35), and the question is where light 2026
lands. Distances in a grid are Manhattan distances, so the target's
cell must sit on a diamond of radius D<sub>i</sub> around each anchor.
But trilateration alone is not enough: for this input the three
diamonds meet in a whole diagonal **segment** - the target happens to
lie where the anchors' diamonds degenerate. The grid's own structure
settles it: the four corner *lights* (degree two, part 1's detector)
must sit at the grid square's corners, each at its anchor distances
and its distance to the target.

So the search (`p2.*`) walks anchor 1's diamond row by row - every
candidate cell on it - and for each candidate tries every placement
of the grid square that the anchors' extent allows (the square's span
comes from the center light's deepest distance). A candidate survives
when some placement takes it *and* all four square corners are
claimed by corner lights (an OR-fold over the corner records). On
both the real input and the statement's own example the survivor is
unique - the run prints the match count beside the answer.

The statement's example is a law: anchors (11,20), (10,22), (12,20),
target light 7 → **(12,22)**, uniquely.

## The build

`run.bend` holds the parse, the maps, the walk, and part 1, all gated:

- **The parse** — `lines.of` walks the text char by char,
  tail-recursively (Base's `String.split` recurses once per character,
  which overflows the machine stack on a real manual's text), and each
  line splits on its dash; `edges.of` bags every `id-target` wire. A
  word that is no number never joins the bag.
- **The state** — degrees and adjacency are Base `Map`s (crit-bit
  trees over the ids' decimal spellings), built by folding the wire
  bag once in each direction — a wire counts at both of its ends.
- **The walk** — a level-synchronous BFS. The walk's state is
  `(adj, (visited, (dists, frontier)))`: the adjacency rides INSIDE the
  state as an affine move (a `+` on a crit-bit tree clones the whole
  tree at every read), each round expands its frontier and conses
  fresh neighbors one level deeper, and an empty frontier is the
  fixpoint. Fuel bounds the rounds; every level admits at least one
  light, so the fuel only has to outlast the lights.
- **The answer** — `far.*` scans the distance map for the deepest
  light (lists.bend's argmax trio shape) and reads its id back.

## Time and memory, measured

The day as shipped, both parts (peak resident set size in brackets -
the interpreted runs carry the JS lane's own runtime, the compiled
binary is the program alone). All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d06/run.bend` (interpreted, the sample) | 0.13 s | ~119 MB |
| `bend d06/run.bend d06/input.txt` (interpreted) | 0.88 s | ~188 MB |
| `./d06/run d06/input.txt` (compiled) | 0.14 s wall, 0.13 s compute | 3.2 MB |
| `bend d06/PROOF.bend` (the gate, 19 laws) | ~51 s | ~200 MB |

The first draft walked the grid quadratically (each round's frontier
seeded with the previous one), costing minutes interpreted and 15 s
compiled; the fix is one line — seed the frontier with `Nil{}`, d05's
`p2.round` shape. A probe over the crit-bit library — the BFS's whole
load of set adds, map sets and lookups, at statement-sample scale —
runs in milliseconds compiled, which cleared Base of all suspicion:
the fault was in the walk, not the maps.

A second probe session pinned part 2's trilateration: the three-diamond
intersection is degenerate (eleven collinear cells for the target),
and only the corner-light checks cut it to one.

## Files

- `run.bend` — the parse, the maps, the walk, both parts' searches
- `LAWS.bend` / `PROOF.bend` — the gate: nineteen laws over the
  statement's samples and its part-2 orientation example, synthetic
  grids, and the dead cases
- `sample.txt` — the statement's seven-line manual (middle light 6)

## Commands

```sh
bend d06/PROOF.bend                      # the day's gate: fourteen laws, seconds
bend d06/run.bend                        # the sample manual (6)
bend d06/run.bend d06/input.txt          # the real input
```
