# Sprawling Warehouse

The full statement of [Advent of Code 2026, day 11](https://adventofcode.com/2026/day/11),
as published. The statement's 12-instruction logistics software is stored
verbatim beside this file (`sample.txt`), and every claim it makes is
pinned as a law in `LAWS.bend`, checked by this folder's gate
(`bend d11/PROOF.bend`), beside synthetic probes beyond the statement:
the count's own arithmetic, the parse's own shapes, and the preimage
walk's own branches.

## The machine

The logistics software runs on one register, the accumulator, and
speaks exactly two instructions, either one optionally gated:

- `acc = acc + X` — add `X` to the accumulator,
- `acc = X - acc` — store `X` minus the accumulator,
- `... if acc < Y` / `... if acc > Y` — run the instruction only when
  the strict comparison holds (at equality neither does).

The program runs top to bottom, once, from the item number `2026`
(the official North Pole hard copy of *pi*); the accumulator at the
end is the item's location ID. The statement's own sample maps `2026`
to `3545`, its add/subtract pair maps `11` to `8` then `85`, and its
gated add runs at `90` then stops at `100`.

## The count

The catch is the width: the software's constants reach past 2^46 and
run negative, and Bend's Base holds no signed 64-bit type — only
`Nat`, `U32` and `F32`. So the accumulator is a hand-built two's
complement count of two base-2^32 digits (`Big`), with every operation
carried by hand, each arithmetic step under 2^32:

- **The add** — the low digits summed in U32's own wrap, the carry read
  off the wrapped sum (it sits below its own addend exactly when the
  sum crossed 2^32), the high digits summed with it.
- **The subtract** — the negation is two's complement (`0 - value`,
  the borrow crossing the seam), then an add.
- **The signed compare** — the sign bits folded away (`xor 2^31`) so
  the high digits compare unsigned, the low digits breaking ties; a
  negative count's folded high digit sits below every non-negative
  one's.
- **The parse** — the digits folded with ×10 + d, long multiplication
  in 16-bit halves so the low digit's carry out is exact (`U32.read`
  reads no sign, so the leading `-` is parsed beside it).
- **The spelling** — long division by ten over the 16-bit halves (the
  walk d10's `Big` spells over four digits), a negative count printing
  its minus before its negated magnitude.

The wrap is exactly mod 2^64, and a program like this one keeps its
values far from the seam — but the design wraps correctly anyway.

## Part 2: every location, backward over runs

The manual's revelation: the software takes a LOCATION and answers the
ITEM stored there — so part 2 asks for the software's whole preimage
of item `2026`, every location ID whose run lands on `2026`, counted.
Location IDs are unconstrained integers.

- **The naive walks explode.** Walked backward as a candidate SET, the
  candidates double at most reflection gates — billions of candidates
  within a real software's own last hundred instructions, unenumerable.
  Walked forward as the composed software's affine PIECES, the piece
  list multiplies the same way. (A forward prototype confirmed it:
  millions of pieces with a hundred instructions still to walk.)
- **But the preimage set is dense.** Each instruction maps the
  candidate set as one or two INTERVALS, so the whole backward walk
  runs over runs of consecutive IDs (`Seg`), one or two runs per run
  per instruction — a handful of runs standing for trillions of IDs.
  The answer, a count past U32's reach, rides in `Big` too.
- **The shape of one backward step.** A run's preimage under an
  instruction is the affine pullback clamped to the gate's own side
  (the IDs whose step fires) beside the run itself clamped to the
  other side (the IDs whose step sleeps) — and the gate's boundary
  keeps the two sides apart: for `if acc < Y` every gated-side piece
  sits below every identity piece, for `if acc > Y` above them, so the
  two emissions simply join in domain order. An ungated instruction is
  a gate that always fires — the same walk over a sentinel bound of
  2^62, one no accumulator ever reaches, its identity side always
  empty. Preimages of disjoint sets are disjoint, so nothing is ever
  deduped — only coalesced.
- **The coalesce is the whole game.** Adjacent runs (the seam the two
  branches hand each other) merge into one; the piece count stays at
  the number of gaps plus one. Without it the count doubles per gated
  instruction — exponential — while every *answer* stays correct.

**The wall — a bug the answers cannot catch.** The first port shipped
the coalesce as dead code: `segs.step.fin` answered the runs joined but
never coalesced them. Every check still passed — the sample's 40, the
statement's own examples, every truncation of the real software
computed against a Python oracle — because a missed merge preserves
each piece's integers and the answer only sums widths. The only
symptom was speed: the piece count doubled per gate, so the run went
from milliseconds to never. The bisect that found it: truncated
slices of the real input (the growth lives in a bounded region of the
program), each slice's per-step *segment trace* spelled live by a
scratch harness and diffed against the oracle's — the first step where
two adjacent pieces survived as two pinned the dead call. The fix is
one line: `segs.step.fin` answers `segs.coa.go` of the join. The
lesson, now this folder's: **an answer-summing test cannot see a
missing merge — validate the walk's own trajectory, per step, against
an oracle.**

## The build

`run.bend` holds the count, the instruction, the parse, and both parts:

- **The parse** — the text is walked char by char into lines (the
  tail-recursive shape, one char per step — the text is far deeper
  than one line), each line split on spaces (`String.split` per line
  only, for the same reason), word 2 picking the shape (`acc` an add,
  a number the subtract), word 4 the add's operand, words 7 and 8 the
  gate.
- **Part 1** — one fold over the instructions, the accumulator a plain
  parameter. The chain is strict — each instruction reads what the one
  before it left — so the fold is sequential by nature.
- **Part 2** — one fold over the reversed instructions, the segment
  list a plain parameter: emit both sides of every run, order the two
  runs (a reflection's cons-walk already ascends), join in domain
  order, coalesce. Each pass is linear in the runs it walks; the whole
  walk is linear in the real software's own size — measured, the
  compiled binary answers both parts in tens of milliseconds, and the
  sequential shape is so far from needing cores that forking it would
  only pay fill costs (bend guide pitfalls, runtime rule 5).

## The gate

Thirty-one laws. Part 1's: the statement's walkthrough over the whole
sample, its add and subtract pair (the second pinning the program's
order), its gated add taken and skipped at the boundary, the
strictness of both comparisons, the count's carry, wrap, negation and
signed compare, the spellings of a negative and a zero, the digit
fold across 2^32 and past U32, and one line of each shape parsed
into its instruction, gate and all. Part 2's: the statement's own
forty location IDs counted, the list's edges pinned (the first ID and
the last locate pi; one step outside on either side locates 2027), a
reflection's single location, both branches of a gate holding at
once, one branch alone, an unreachable target holding none, and a
dense run of two — the seam the two branches hand each other.

## Time and memory, measured

The day as shipped (both parts), peak resident set size in brackets —
the interpreted runs carry the JS lane's own runtime, the compiled
binary is the program alone. All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d11/run.bend` (interpreted, the sample) | 0.14 s | ~130 MB |
| `bend d11/run.bend d11/input.txt` (interpreted) | 0.34 s | ~284 MB |
| `./d11/run d11/input.txt` (compiled) | 0.04 s | ~8 MB |
| `bend d11/PROOF.bend` (the gate, 31 laws) | 1.9 s | ~219 MB |

## Files

- `run.bend` — the count, the instruction, the parse, and both parts
- `LAWS.bend` / `PROOF.bend` — the gate: thirty-one laws over the
  statement's sample and examples, the count's own arithmetic, the
  parse's own shapes, and the preimage walk's own branches
- `sample.txt` — the statement's logistics software, verbatim

## Commands

```sh
bend d11/PROOF.bend                      # the day's gate: thirty-one laws
bend d11/run.bend                        # the statement's sample (3545, 40)
bend d11/run.bend d11/input.txt          # the real software
bend d11/run.bend -o d11/run             # the compiled binary
```
