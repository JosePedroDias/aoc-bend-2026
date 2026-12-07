# Lava Flows

The full statement of [Advent of Code 2026, day 7](https://adventofcode.com/2026/day/7),
as published. The statement's sample document is stored verbatim beside
this file: `sample.txt` (the eight-line hat document whose SHOVEL is at
`10185,13797`). Every claim the statement makes — A, B, D, C, the
SHOVEL itself, the decoys it warns about — is pinned as a law in
`LAWS.bend` and checked by this folder's gate (`bend d07/PROOF.bend`).

## The story

The Elves need the emergency backup shovel, and its location
instructions (the puzzle input) describe a set of 2D locations, each
named by a unique sequence of capital letters, in three ways:

- `X is at 123,456` — absolute coordinates,
- `Y is -2,+8 from X` — an offset from another location,
- `Z is between X and Y` — exactly halfway between two locations.

The Elf warns that the document holds "a lot of extra unrelated
instructions for non-shovel things". Part 1 asks for the coordinates
of the `SHOVEL`.

## The model: the document is a constraint system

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

## The arithmetic: exact halfway in fixed point

"Exactly halfway" can halve into fractions, so the points live in
fixed point: every coordinate scaled by 2^16, a midpoint the halving
of a scaled sum — exact while halving chains stay sixteen deep and
coordinates stay below 2^15, a generous envelope over the statement's
world (the sample's chains are two deep). A seventeenth halving would
meet an odd sum; it is **refused and counted** (once — the operands
are fixed forever, so the refused set remembers it), never silently
floored. The run prints both tripwires beside the answer:
`verify conflicts` and `deep refusals` both read zero on a healthy
document, on the sample and on the real input alike.

## The build

`run.bend` holds the parse, the sweeps, the verify and part 1, all
gated:

- **The parse** — `lines.of` walks the text char by char,
  tail-recursively (Base's `String.split` recurses once per character,
  which overflows the machine stack on a real hat-document), then each
  line is split on its spaces and read by its shape: four words an
  absolute instruction, five a relative one, six a midpoint one.
- **The state** — `(progress, (points, (refused, (resolved,
  (conflicts, deep)))))`: the sweep's marker, the points (a crit-bit
  `Map` keyed by name, one path per look — guide/lessons.md rule 14),
  the refused midpoints (a `Set`), and three counters.
- **The sweeps** — `round` walks the instruction list once, firing
  each instruction and rebuilding the list in its own order (a plain
  list is affine — one walk consumes it); `fix` recurses on Nat fuel
  (1024 sweeps; every admitting sweep pins a name, so the fuel only
  has to outlast the names).
- **The verify** — one pass: fully-pinned instructions compared
  exactly (`2z = a + b` in the scaled integers, so the midpoint check
  divides nothing).
- **The answer** — `p1.of` looks up any name; `part1` asks for
  `SHOVEL`; the accessors unscale (`x`, `y`) and expose the
  remainders (`xr`, `yr`) and the tripwires.

## Time and memory, measured

The day as shipped, part 1:

| run call | wall |
|---|---|
| `bend d07/run.bend` (interpreted, the sample) | 0.2 s |
| `bend d07/run.bend d07/input.txt` (interpreted) | 0.2 s |
| `./d07/run d07/input.txt` (compiled) | 0.6 s (0.03 s of it compute) |
| `bend d07/PROOF.bend` (the gate, 36 laws) | 7.4 s |

The propagation is so map-cheap that the interpreted input run sits at
the JS lane's own startup: the whole document - every sweep, the
verify pass, both tripwires - costs about as much as reading it.

## Files

- `run.bend` — the parse, the sweeps, the verify, part 1
- `LAWS.bend` / `PROOF.bend` — the gate: thirty-six laws over the
  statement's own unfolding, the reverse firings, the exact half, the
  refused seventeenth halving, the tripwires and the dead cases
- `sample.txt` — the statement's eight-line hat document (SHOVEL at
  10185,13797)

## Commands

```sh
bend d07/PROOF.bend                      # the day's gate: thirty-six laws
bend d07/run.bend                        # the sample document
bend d07/run.bend d07/input.txt          # the real input
```
