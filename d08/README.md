# Word Pass

The full statement of [Advent of Code 2026, day 8](https://adventofcode.com/2026/day/8),
as published. The statement's sample parameter file is stored verbatim
beside this file: `sample.txt` (seed `abcde`, password at `60`, eight
letters long — the password `dceacbed`). Every claim the statement
makes — the parse, all eleven published step strings, the published
71-letter string the growth stops at, both passwords — is pinned as a
law in `LAWS.bend` and checked by this folder's gate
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

Both parts ask for a word, so both parts answer a `String`.

## Part 1's model: grow, then read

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

## Part 2's model: derive, never store

The warden's protocol adds 10^14 to the password start. The grown
string would hold a hundred trillion letters — past storing — and
the *positions themselves* are past a U32 (4.29·10^9) and past a
unary `Nat` (10^14 cons cells). So part 2 never grows the string at
all: every letter is **derived**.

A position `p` past the seed was written by exactly one step — the
unique N with `L_{N-1} < p ≤ L_N`, where `L_N = l0 + N(N+1)/2` is the
string's length after N steps — written as that step's k-th appended
letter, `k = p − L_{N-1}`. The k-th letter appended is the window's
k-th *from its end*, so `p` traces back to the source position

```
p' = 2N + L_{N-1} − p
```

and the source is smaller than `p` (it sits at `2N−k ≤ 2N−1` while
`p` itself sits past `L_{N-1} ≥ N`): the window is a mirror, and
every hop descends — from 10^14, one hop lands under 3·10^7, the
next under a million, and a handful of hops land inside the seed,
whose own letter is the answer. The zero-shift law runs this
machinery on the sample's unshifted password and answers exactly
what part 1's growth answers — the two implementations check each
other — and the protocol's own example (`edebcaac`, eight letters
each traced from 10^14) is gated in full.

The writing step N is found by binary search over the triangle
numbers. The search's cover is `p` itself once `p` fits a U32
(`L_p ≥ p` always), else the 2^26-step cover (its length ~2.25·10^15,
past any start a 48-bit `Nat.read` can spell). A deep letter costs
~82 probes, each probe one triangle — the whole sample ~652.

## The arithmetic: exact 64-bit over U32 pairs

The deep positions live in `Big{hi, lo}` — an unsigned 64-bit
integer, `hi·2^32 + lo`. The kit is hand-rolled and law-pinned, the
d07 fixed-point spirit one width up:

- **The wrap is the carry.** `+`, `−` are limb-wise with the low
  limbs' carry (borrow) detected by wrap-around (`U32.is_lt` on the
  sum against its own first operand) and carried into the high limbs
  (`p2_the_carry_crosses_the_word_boundary`).
- **The mul is the schoolbook.** `big.mul` splits both U32s into
  16-bit halves — every partial fits a U32 — sums the middle two
  with their 33rd bit kept, and assembles the low limb so it cannot
  wrap (`(s mod 2^16)·2^16 + t0l < 2^32`), the wrap `U32.mul` would
  have dropped (`p2_the_product_of_the_full_words`: the extremes'
  product is `2^64 − 2^33 + 1`).
- **The halving is exact.** `n(n+1)` is even, and the halving brings
  the high limb's last bit down as 2^31 (`p2_the_halving_is_exact`).
- **The comparison is lexicographic.** High limbs first, low limbs
  on the tie (`p2_the_high_limbs_decide_first`).

## The build

`run.bend` holds the parse, part 1's growth, and part 2's trace:

- **The parse** — the lines come out of the tail-recursive char walk
  (d06's `lines.of`; Base's `String.split` recurses once per
  character, and the parse ceiling is the text's length —
  bend guide pitfalls, runtime rule 6), then each line is split on its spaces
  and read by its shape: two words a seed line, three a parameter
  line, the label's second word telling which parameter the value
  is. The lines are a bag — the parse reads labels, not positions,
  so the line order never matters (law-pinned).
- **Part 1's growth** — `step.of` is Base's kit composed:
  `String.drop` walks to the window, `String.take` cuts it,
  `String.reverse` turns it around, `++` glues it on. The loop
  carries the *letters-still-missing* count: `Nat.sub` saturates, so
  the count reaches exactly zero the step the boundary is crossed,
  overshoot and all — the count's own shape is the stop verdict, no
  length re-walked, no comparison run. The `need`-sized fuel is a
  ceiling only (the d06/d07 verdict-travels-as-argument shape).
- **Part 2's trace** — `written.by` binary-searches the writing
  step (`written.find`, a three-mode machine: a computed verdict can
  never be a match scrutinee, so every verdict travels as a
  call-result argument into the next recursion); `trace.back`
  applies the mirror; `letter.at` hops until the position sits
  inside the seed (a two-mode machine, its fuel a ceiling only —
  every hop descends past `2·√(2p)`); `p2.go` walks the password's
  positions, each letter derived on its own.

## The laws

Forty-five laws, in `LAWS.bend`:

- the statement's own unfolding — the sample file's parse, all
  eleven published step strings (each fed the published intermediate
  before it, so every window is pinned exactly), the growth stopping
  at the published 71-letter string, and the published password
  `dceacbed`;
- the stop condition's boundary, the read's 1-indexing, the line
  order, and the degenerate seeds;
- part 2's kit — the carry, the borrow, the lexicographic order, the
  schoolbook (from the 16-bit extremes to the full words' product),
  the exact halving, the shift's limbs;
- part 2's trace — the triangle lengths (the sample's own sixty, and
  the deep `L_14142136`), the writing steps (small and deep), the
  hops (the sample's password first letter in two hops, and the deep
  hop), the zero-shift agreement with part 1, the in-seed password,
  and the protocol's shifted example in full: `edebcaac`, eight
  letters each traced from 10^14 down to the seed.

## Time and memory, measured

The day as shipped, both parts (peak resident set size in brackets —
the interpreted runs carry the JS lane's own runtime, the compiled
binary is the program alone). All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d08/run.bend` (interpreted, the sample) | 0.14 s | ~129 MB |
| `bend d08/run.bend d08/input.txt` (interpreted) | 0.13 s | ~127 MB |
| `./d08/run d08/input.txt` (compiled) | 0.01 s | 1.6 MB |
| `bend d08/PROOF.bend` (the gate, 45 laws) | 6.5 s | ~223 MB |

Part 2 costs the run nothing measurable — the trace derives each
letter in ~82 probes of exact 64-bit arithmetic — and the gate's 6.5
seconds are dominated by the full deep law, the eight `edebcaac`
letters reduced through the checker (~652 triangle probes, each a
law-pinned schoolbook mul).

## Files

- `run.bend` — the parse, part 1's growth, part 2's 64-bit kit and
  trace, both parts
- `LAWS.bend` / `PROOF.bend` — the gate: forty-five laws over the
  statement's published unfolding, the synthetic probes, and part 2's
  kit, hops and shifted example
- `sample.txt` — the statement's three-line parameter file (password
  `dceacbed`, shifted `edebcaac`)

## Commands

```sh
bend d08/PROOF.bend                      # the day's gate: forty-five laws
bend d08/run.bend                        # the sample parameter file
bend d08/run.bend d08/input.txt          # the real input
```
