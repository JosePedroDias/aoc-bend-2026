# Sprawling Warehouse

The full statement of [Advent of Code 2026, day 11](https://adventofcode.com/2026/day/11),
as published. The statement's 12-instruction logistics software is stored
verbatim beside this file (`sample.txt`), and every claim it makes is
pinned as a law in `LAWS.bend`, checked by this folder's gate
(`bend d11/PROOF.bend`), beside synthetic probes beyond the statement:
the count's own arithmetic and the parse's own shapes.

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

## The build

`run.bend` holds the count, the instruction, the parse, and the run:

- **The parse** — the text is walked char by char into lines (the
  tail-recursive shape, one char per step — the text is far deeper
  than one line), each line split on spaces (`String.split` per line
  only, for the same reason), word 2 picking the shape (`acc` an add,
  a number the subtract), word 4 the add's operand, words 7 and 8 the
  gate.
- **The run** — one fold over the instructions, the accumulator a
  plain parameter. The chain is strict — each instruction reads what
  the one before it left — so the fold is sequential by nature, and
  the work is far too small to pay a fork's fills.

## The gate

Nineteen laws: the statement's walkthrough over the whole sample, its
add and subtract pair (the second pinning the program's order), its
gated add taken and skipped at the boundary, the strictness of both
comparisons, the count's carry, wrap, negation and signed compare, the
spellings of a negative and a zero, the digit fold across 2^32 and
past U32, and one line of each shape parsed into its instruction, gate
and all.

## Time and memory, measured

The day as shipped (part 1; part 2 lands with the statement's second
half), peak resident set size in brackets — the interpreted runs carry
the JS lane's own runtime, the compiled binary is the program alone:

| run call | wall | peak memory |
|---|---|---|
| `bend d11/run.bend` (interpreted, the sample) | 0.1 s | ~175 MB |
| `bend d11/run.bend d11/input.txt` (interpreted) | 0.2 s | ~175 MB |
| `./d11/run d11/input.txt` (compiled) | 0.4 s | ~2 MB |
| `bend d11/PROOF.bend` (the gate, 19 laws) | 0.9 s | ~250 MB |

## Files

- `run.bend` — the count, the instruction, the parse, and part 1
- `LAWS.bend` / `PROOF.bend` — the gate: nineteen laws over the
  statement's sample and examples, the count's own arithmetic, and
  the parse's own shapes
- `sample.txt` — the statement's logistics software, verbatim

## Commands

```sh
bend d11/PROOF.bend                      # the day's gate: nineteen laws
bend d11/run.bend                        # the statement's sample (3545)
bend d11/run.bend d11/input.txt          # the real software
bend d11/run.bend -o d11/run             # the compiled binary
```
