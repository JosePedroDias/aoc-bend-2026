# Word Pass

The full statement of [Advent of Code 2026, day 8](https://adventofcode.com/2026/day/8),
as published. The statement's sample parameter file is stored verbatim
beside this file: `sample.txt` (seed `abcde`, password at `60`, eight
letters long — the password `dceacbed`). Every claim the statement
makes — the parse, all eleven published step strings, the published
71-letter string the growth stops at, the password itself — is pinned
as a law in `LAWS.bend` and checked by this folder's gate
(`bend d08/PROOF.bend`), beside synthetic probes beyond the statement:
the boundary the growth stops at, the line order, and the degenerate
seeds.

## The story

The pass password word is generated *anticryptographically* from a
seed and two parameters. The seed is extended step by step: on step N,
find the N letters that start from the Nth letter of the string
(positions `N..2N-1`, the string 1-indexed), and copy those letters
*in the reverse order* to the end of the string. Once the string is
long enough to contain the password, the password is the `len`
letters starting from the `start`-th.

Part 1 asks for the password itself — a word, so `part1` answers a
`String`, not a number.

## The model

- **The growth is quadratic.** Step N appends N letters, so the
  length after N steps is `seed + N(N+1)/2`: the string a password
  asks for is about as long as the password is deep, and the step
  count only about the square root of that. The statement's own
  sample grows a 5-letter seed for eleven steps to a 71-letter
  string.
- **"Long enough" is a position.** The password lives at positions
  `start..start+len-1`, so the growth stops the moment the string
  holds `start+len-1` letters — reached exactly or overshot by the
  last step, both of which the boundary laws pin.
- **The read is 1-indexed.** The password is the `len` letters from
  the `start`-th: drop `start-1`, take `len`.

## The build

`run.bend` holds the parse, the growth, and the read:

- **The parse** — the lines come out of the tail-recursive char walk
  (d06's `lines.of`; Base's `String.split` recurses once per
  character, and the parse ceiling is the text's length —
  guide/lessons.md rule 16), then each line is split on its spaces
  and read by its shape: two words a seed line, three a parameter
  line, the label's second word telling which parameter the value is.
  The lines are a bag — the parse reads labels, not positions, so
  the line order never matters (law-pinned).
- **The positions are `Nat`.** Base's string kit speaks `Nat`, so the
  step number, the lengths, and the parameters all live in unary
  `Nat` end to end — exact, unbounded, and conversion-free.
- **The growth** — `step.of` is Base's kit composed: `String.drop`
  walks to the window, `String.take` cuts it, `String.reverse` turns
  it around, `++` glues it on. The loop carries the
  *letters-still-missing* count, not the length: `Nat.sub`
  saturates, so the count reaches exactly zero the step the boundary
  is crossed, overshoot and all — the count's own shape (`0n` or
  `1n+…`) is the stop verdict, so no length is ever re-walked and no
  comparison is ever run. The `need`-sized fuel is a ceiling only:
  every step adds at least one letter, so it always outlasts the
  growth, and the honest exit is the count itself (the d06/d07
  verdict-travels-as-argument shape).
- **The read** — `pass.of` drops `start-1` and takes `len`.

## The laws

Twenty-one laws, in `LAWS.bend`:

- the statement's own unfolding — the sample file's parse, all
  eleven published step strings (each fed the published intermediate
  before it, so every window is pinned exactly), the growth stopping
  at the published 71-letter string, and the published password
  `dceacbed`;
- the stop condition's boundary — sixty letters reached exactly
  stops, sixty-one costs one more step;
- the read — `pass.of` on a ten-letter string pins the 1-indexing;
- the order — the sample's lines shuffled answer the same password;
- the degenerate cases — a seed already long enough grows not at
  all, the password can be the seed's own first letter, and a
  two-letter seed grows with its window at the string's tight
  boundary.

## Time and memory, measured

The day as shipped, part 1 (peak resident set size in brackets —
the interpreted runs carry the JS lane's own runtime, the compiled
binary is the program alone):

| run call | wall | peak memory |
|---|---|---|
| `bend d08/run.bend` (interpreted, the sample) | 0.14 s | 149 MB |
| `bend d08/run.bend d08/input.txt` (interpreted) | 0.14 s | 141 MB |
| `./d08/run d08/input.txt` (compiled) | 0.01 s | 1.7 MB |
| `bend d08/PROOF.bend` (the gate, 21 laws) | 0.15 s | 141 MB |

## Files

- `run.bend` — the parse, the growth, the read, and part 1
- `LAWS.bend` / `PROOF.bend` — the gate: twenty-one laws over the
  statement's published unfolding and the synthetic probes
- `sample.txt` — the statement's three-line parameter file (password
  `dceacbed`)

## Commands

```sh
bend d08/PROOF.bend                      # the day's gate: twenty-one laws
bend d08/run.bend                        # the sample parameter file
bend d08/run.bend d08/input.txt          # the real input
```
