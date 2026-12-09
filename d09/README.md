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
closed loop, and the score's own arithmetic.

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

## Part 2: pending

Part 2 asks for the full repair: every damaged trace completed so that
all traces form ONE single closed circuit. The statement's own worked
examples: the 6×6 walkthrough board repairs to `662985` microseconds,
the 10×10 to `2663193`. The solver is designed and verified against both
published examples (and the repaired boards' shapes match the
statement's cell for cell), but the Bend port of the repair search is
not yet in `run.bend` - `part2` still answers a placeholder. The laws for
it land with the port.

## Time and memory, measured

The day as shipped (part 1), peak resident set size in brackets - the
interpreted runs carry the JS lane's own runtime, the compiled binary
is the program alone:

| run call | wall | peak memory |
|---|---|---|
| `bend d09/run.bend` (interpreted, the 6×6) | 0.17 s | 164 MB |
| `bend d09/run.bend d09/input.txt` (interpreted) | 0.21 s | 198 MB |
| `./d09/run d09/input.txt` (compiled) | 0.02 s | 2.1 MB |
| `bend d09/PROOF.bend` (the gate, 28 laws) | 21 s | ~200 MB |

## Files

- `run.bend` — the parse, part 1's deduction, the score, both parts
- `LAWS.bend` / `PROOF.bend` — the gate: twenty-eight laws over the
  statement's boards and totals, the statement's 26×3 position-factor
  example, the synthetic probes, and the score's own arithmetic
- `sample6x6a/b.txt`, `sample10x10a/b.txt` — the statement's boards,
  each damaged board beside its published deduction

## Commands

```sh
bend d09/PROOF.bend                      # the day's gate: twenty-eight laws
bend d09/run.bend                        # the 6×6 walkthrough board (290521)
bend d09/run.bend d09/sample10x10a.txt   # the 10×10 board (1853455)
bend d09/run.bend d09/input.txt          # the real mainboard
```