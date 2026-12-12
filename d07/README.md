# Lava Flows

The full statement of [Advent of Code 2026, day 7](https://adventofcode.com/2026/day/7),
as published. The statement's sample document is stored verbatim beside
this file: `sample.txt` (the eight-line hat document whose SHOVEL is at
`10185,13797`). Every claim the statement makes — A, B, D, C, the
SHOVEL itself, the decoys it warns about — is pinned as a law in
`LAWS.bend` and checked by this folder's gate (`bend d07/PROOF.bend`),
beside synthetic documents beyond the statement: the reverse firings,
the exact half, the refused seventeenth halving, and part 2's cycles,
coincidences, halves and negative offsets.

## The story

The Elves need the emergency backup shovel, and its location
instructions (the puzzle input) describe a set of 2D locations, each
named by a unique sequence of capital letters, in three ways:

- `X is at 123,456` — absolute coordinates,
- `Y is -2,+8 from X` — an offset from another location,
- `Z is between X and Y` — exactly halfway between two locations.

The Elf warns that the document holds "a lot of extra unrelated
instructions for non-shovel things". Part 1 asks for the coordinates
of the `SHOVEL`. Part 2 asks for the barrel of quantum uncertainty,
buried "under a giant `X`" — a location actually named `X` that no
one-instruction-at-a-time reading can pin.

## Part 1's model: the document is a constraint system

The trap is to read the instructions as one-way definitions. They are
not: the same name can be described by several lines, and each line is
a *constraint* that can pin any one of its names —

- `Y is d from X` pins Y from X, **or X from Y** (the offset flips),
- `Z is between X and Y` pins Z from X and Y, **or X from Z and Y, or
  Y from Z and X** (the far end is `2Z − near end`),
- `X is at a,b` pins X outright.

Every instruction is **true** — the extra ones locate non-shovel
things, they do not lie — so the whole document is one consistent
system, and the solver is plain constraint propagation:

1. **Sweep** the instructions in order; any instruction with exactly
   one unknown name pins it (the first pin wins).
2. **Repeat** until a sweep pins nothing — the fixpoint. The sweep's
   marker (the last name pinned fresh, a `Maybe` in the state — the
   d06 frontier shape) is what decides, because a match can only
   scrutinize a parameter or a field.
3. **Verify**: every fully-pinned instruction is checked against the
   points it claims, exactly, once. On a consistent document the
   conflict count is zero — a parse or arithmetic bug lands there,
   which is what makes it a tripwire worth printing.

The `SHOVEL` is looked up at the fixpoint. What the propagation cannot
reach (the sample's `G`/`H` decoys) simply stays unknown, exactly as
the statement's walkthrough implies.

## Part 1's arithmetic: exact halfway in fixed point

"Exactly halfway" can halve into fractions, so the points live in
fixed point: every coordinate scaled by 2^16, a midpoint the halving
of a scaled sum — exact while halving chains stay sixteen deep and
coordinates stay below 2^15, a generous envelope over the statement's
world (the sample's chains are two deep). A seventeenth halving would
meet an odd sum; it is **refused and counted** (once — the operands
are fixed forever, so the refused set remembers it), never silently
floored. The run prints both tripwires beside the answer:
`verify conflicts` and `deep refusals` both read zero on a healthy
document.

## Part 2's model: the document is a linear system

The X's chain bottoms out in coincidences no single instruction can
fire: two lines claiming the same offset from different references
make the references coincide; midpoints of equally-shifted pairs pin
a difference nobody states outright; cycles of offsets and midpoints
never bottom out forward. So part 2 reads the document as the linear
system it is:

- **Columns** — every name, numbered by first appearance (the ones
  part 1 pinned too: the numbering is only the elimination's working
  order).
- **Rows** — every instruction that does not merely pin a name in
  part 1 becomes one equation over the columns: `Y is d from X` is
  `Y − X = d`, `Z is between X and Y` is `2Z − X − Y = 0`. The
  pinned names fold into the row's right-hand side; the unpinned ones
  become its entries.
- **Forward pass** — a row whose leading column already has a pivot
  folds flat against it (its own leading entry cancels exactly); one
  whose column is free is normalized into the pivot for that column.
  A row reduced to nothing is the document agreeing with itself — or
  disagreeing, which is counted.
- **Backward pass** — the pivot columns from the top down, each
  eliminated from every earlier pivot row. What survives with
  entries is a relation among free names; what reduces to nothing
  means its column's value is the right-hand side itself.
- **Merge and verify** — the determined values are lifted to part
  1's 2^16 scale, merged into its points, and the whole document is
  verified exactly there: a value that lied would die in the verify,
  not in the answer.

## Part 2's arithmetic: exact elimination in fixed point

The elimination meets fractions (midpoints halve), but everything it
meets is dyadic, so it runs in exact **2^4 fixed point over U32** —
the same wraparound-is-the-sign arithmetic part 1 already uses for
its offsets. Three rules carry it, each pinned as a law:

- **The wrap is the sign.** A high-bit U32 *is* its negative; `+`,
  `−` and `×` wrap mod 2^32 exactly as two's-complement signed
  arithmetic (`p2_the_wrap_is_the_sign`).
- **A right shift must respect the wrap.** `U32.div` floors
  *unsigned*, so halving a high-bit (negative) value silently loses
  2^31 per step. The arithmetic shift restores the weight by hand —
  `x/2 + 2^31` once halved, and the fold's scale-shift adds back
  `2^32 − 2^28` (`p2_the_halving_respects_the_wrap`,
  `p2_a_negative_product_shifts_truly`).
- **The pivot's normalization is a walk, not a division.** A fresh
  pivot's head is a power of two (the instruction shapes make it so),
  so dividing by it is halving the quotient while the head's
  magnitude walks down to the scale's own one, doubling while under
  (`p2_the_division_walks_the_exponent`). A head that broke the
  power-of-two law could not round-trip — quotient times head must
  equal the right-hand side again — and the pivot's creation counts
  every failure, loudly, never trusting it.

Why not a float? An F32 build of this pipeline computes the same
answer, but the checker reduces no `F32` operation, so no law over a
float pipeline can ever gate — and the exact version is simpler
anyway: the float's epsilon drop, its abs and its rounding all
disappear into exact zero-tests and shifts.

## The build

`run.bend` holds the parse, the sweeps, the verify, and both parts:

- **The parse** — `lines.of` walks the text char by char,
  tail-recursively (Base's `String.split` recurses once per character,
  which overflows the machine stack on a real hat-document), then each
  line is split on its spaces and read by its shape: four words an
  absolute instruction, five a relative one, six a midpoint one.
- **The state** — `(progress, (points, (refused, (resolved,
  (conflicts, deep)))))`: the sweep's marker, the points (a crit-bit
  `Map` keyed by name, one path per look — bend guide pitfalls, runtime rule 4),
  the refused midpoints (a `Set`), and three counters.
- **The sweeps** — `round` walks the instruction list once, firing
  each instruction and rebuilding the list in its own order (a plain
  list is affine — one walk consumes it); `fix` recurses on Nat fuel
  (1024 sweeps; every admitting sweep pins a name, so the fuel only
  has to outlast the names).
- **The verify** — one pass: fully-pinned instructions compared
  exactly (`2z = a + b` in the scaled integers, so the midpoint check
  divides nothing).
- **The entries** — each row composed from its instruction's (name,
  coefficient) slots, the offset's *signs* carried onto the
  right-hand side (`p2.signed`), pinned names folded into the
  right-hand sides and unpinned ones consed as entries in column
  order (`ents.ins`, a one-def insertion machine).
- **The elimination** — the numbering, the rows, the forward pass and
  the backward pass are mode machines (`p2.cols`, `p2.rows`,
  `p2.forward`, `p2.back`): a computed verdict can never be a match
  scrutinee, so every verdict travels as a call-result argument into
  the next recursion (the d06 `bfs.round` shape, applied throughout).
  The fold `xs − f·ys` is itself a five-mode machine (`p2.sub`)
  merging two column-ordered entry lists with exact cancellation.
- **The answers** — `p1.of` looks up any name at the fixpoint;
  `p2.of` runs the fixpoint, then the elimination, then the merge and
  the verify; `part1` asks for `SHOVEL`, `part2` for `X`. The
  accessors unscale (`x`, `y`), expose the remainders (`xr`, `yr`)
  and print the tripwires beside the answer (conflicts, and the
  determined count with the round-trip failures folded in — a
  healthy document reads zero, zero).

## Time and memory, measured

The day as shipped, both parts (peak resident set size in brackets —
the interpreted runs carry the JS lane's own runtime, the compiled
binary is the program alone). All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d07/run.bend` (interpreted, the sample) | 0.3 s | ~273 MB |
| `bend d07/run.bend d07/input.txt` (interpreted) | 0.55 s | ~380 MB |
| `./d07/run d07/input.txt` (compiled) | 0.17 s wall, 0.16 s compute | 3.0 MB |
| `bend d07/PROOF.bend` (the gate, 69 laws) | ~16 s | ~383 MB |

Part 1 alone sits at the JS lane's own startup; part 2 re-runs the
whole part-1 pipeline for its own fixpoint and then eliminates, which
keeps the whole interpreted solve at half a second — and the compiled
binary runs the entire two-part solve in 0.17 s.

## Files

- `run.bend` — the parse, the sweeps, the verify, both parts
- `LAWS.bend` / `PROOF.bend` — the gate: sixty-nine laws over the
  statement's own unfolding, the reverse firings, the exact half, the
  refused seventeenth halving, the tripwires, the dead cases, and
  part 2's cycles, coincidences, halves, negative offsets and the
  fixed point's own arithmetic
- `sample.txt` — the statement's eight-line hat document (SHOVEL at
  10185,13797)

## Commands

```sh
bend d07/PROOF.bend                      # the day's gate: sixty-nine laws
bend d07/run.bend                        # the sample document
bend d07/run.bend d07/input.txt          # the real input
```
