# Rhythmic Factory

The full statement of [Advent of Code 2026, day 5](https://adventofcode.com/2026/day/5),
as published. The statement's sample row is stored verbatim beside this
file: `sample.txt` (the six buttons `[9] [*9] [/2] [1->9] [oct] [bksp]`,
reachable sum 4268). Every example the statement gives — each button
kind's presses, the sequences its reachable list spells, and the sample
row itself — is pinned as a law in `LAWS.bend` and checked by this
folder's gate (`bend d05/PROOF.bend`).

## The story

Past the mountain pass stands a manufacturing facility, and in one of
its rooms the Elves are stuck in front of what turns out to be a
*fancy microwave*. Its screen displays digits, starting at `0`, and its
buttons — the puzzle input, one bracketed word per button — are
unusual:

| button | a press does | the statement's example |
|---|---|---|
| `[A]` | appends digit `A`; a displayed value of `0` is replaced | `[3]` on `0` → `3`, again → `33` |
| `[*A]` | multiplies the value by `A` | `[*11]` on `123` → `1353` |
| `[/A]` | divides the value by `A`, floored | `[/7]` on `118` → `16`, again → `2` |
| `[A->B]` | rewrites every digit `A` in the display to `B` | `[1->8]` on `101` → `808` |
| `[oct]` | shows the value's octal digits, read as decimal | `[oct]` on `123` → `173`, again → `255` |
| `[bksp]` | drops the rightmost digit; a lone digit leaves `0` | `[bksp]` on `26` → `2` → `0` → `0` |

Part 1 asks for the sum of every number reachable in **at most three
presses** from `0` — the sample row's answer is 4268. Part 2 lifts the
press budget but caps the screen at four digits — the same row's
answer 35332647. Per AoC etiquette (AGENTS.md) neither the input nor
either part's answer to it enters this repo — the statement samples
and the laws over them are the committed record.

## The display is digits, not a number

The screen *displays digits*, so the display is the digit string
itself, and the statement says so twice:

- `[0->8]` on `0` answers `8` — the `0` display holds **one `0` to
  swap**. A bare number has no `0` in it; a digit string does.
- `[A]`'s parenthetical keys on *"the displayed value was 0"* — not on
  the string `"0"`.

The two readings agree until a swap mints leading zeros: `[1->0]` on
`10` shows `00`, a value 0 whose digits differ from `"0"`'s — and the
next press tells them apart (`[0->8]` answers 88 on `"00"`, 8 on
`"0"`; `[3]` replaces either, keying on the value). So every press
takes and answers a `String`, the arithmetic buttons read the
display's value (`U32.read`, unwrapped once in `value.got`) and show
the canonical digits of their answer (`U32.show`), and three
beyond-the-statement laws pin the string model: `swap_can_show_leading_zeros`,
`a_zero_valued_display_is_replaced`, `swap_counts_the_leading_zeros`.

For part 1 the distinction is provably moot — a leading-zero display
takes at least three presses to build (`[1][0][1->0]`), lands on a
value already reachable with none, and a fourth press never comes —
but the model is the statement's, and part 2 has not shown its hand
yet.

## --- Part Two ---

Any number of presses now, but the screen can only display **at most
four digits** — a button whose result would exceed them does nothing
(the display stands still). The statement's sample row answers
35332647 under the same six buttons.

The cap's letter is the display's: *the screen shows at most four
digits* — a value-keyed cap would let five characters show, which the
statement forbids outright. The two readings only ever diverge on a
leading-zero display five characters long (`[1->0]` then `[2]` on
`"0123"`), which takes a swap-to-zero to build — no such row in the
sample, and the walk is written to the statement's letter regardless.

With the cap, the state space is finite — 11110 digit strings of at
most four digits — so the reachable set **closes**: `part2` walks one
frontier per round (press every display the last round admitted,
offer every answer), a round that admits nothing the end. Two of
Base's `Set`s hold the closure — a `Map` crit-bit tree over `String`
keys, one path per look — one keyed by the displays themselves (the
digit strings, so `"0"` and `"00"` stay apart), one by each value's
decimal spelling (a display's value counts once, however many
displays spell it). Two honest edges ride along: the key folds only
after the length check (a long result's arithmetic could wrap), and a
multiplier past four digits never presses at all — its product cannot
show on this screen, and on the zero display it was the `0` already
there.

## The build

`run.bend` holds the parse, the six presses, and both parts' walks,
all gated:

- **The parse** — `btns.of`: trim the row's ends, split on spaces,
  parse each word. Each button kind is one deep pattern
  (`[oct]` is `SCon{'o', SCon{'c', SCon{'t', SCon{']', SNil{}}}}}`), a
  digit-lead word is checked with `Char.is_digit`, and anything
  without a button's shape answers `None` and never joins the row.
- **The six presses** — `digit.press`, `mul.press`, `div.press`,
  `swap.walk`, `oct.press` (a Nat-fueled digit walk — no `U32`
  shrinks before the termination checker's eyes), `bksp.press` (two
  reversals; the `+` scrutinee of `bksp.fin` is `bend guide pitfalls`
  runtime rule 2's witness). `press.step` dispatches one button, `press.all` folds a
  row — the statement's `[9][oct][bksp]` spellings.
- **Part 1's walk** — three rounds of press-everything-so-far
  (`reach.rounds`), then a bag that admits a value only when absent
  (`uniq.seen`/`uniq.add`), summed by a fold. The statement's
  twenty-two sample values are the gate's law.
- **Part 2's closure** — the frontier search above, on the two Sets,
  stopping the moment a level admits nothing (the fixpoint; the fuel
  only bounds the worst case). The statement's 35332647 is checked by
  the run, not the gate — its closure costs the proof checker minutes,
  and a gate must stay fast — so the gate carries the cap's small
  closures instead: the append cap, the backspace round trip, a
  swapped seed doubling into the mul cap, the zero-only rows.

## Time and memory, measured

The day as shipped, both parts. Interpreted rows are the median of 3;
the compiled row is the steady state after its one-off build warm-up
(d04's README pins the warm-up). All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d05/run.bend` (interpreted, the sample: 4268 / 35332647) | 0.54 s | — |
| `bend d05/run.bend d05/input.txt` (interpreted) | 0.60 s | ~375 MB |
| `./d05/run d05/input.txt` (compiled) | ~40 ms | 3.9 MB |
| `bend d05/PROOF.bend` (the gate, 37 laws) | 6.0 s | ~376 MB |

The interpreted lane holds its ~24 MB print-only floor (d04's
measurement) plus both parts' state — part 1's reachable list and
part 2's two crit-bit trees and frontier lists — and runs ~2.7× CPU
while it walks. The gate sits well under the pipeline's one-minute
rule. Re-take any time:

```sh
/usr/bin/time -l bend d05/run.bend d05/input.txt
bend d05/run.bend -o d05/run && /usr/bin/time -l ./d05/run d05/input.txt
```

## Files

- `run.bend` — the parse, the six presses, both parts' walks
- `LAWS.bend` / `PROOF.bend` — the gate: thirty-seven fast laws over
  the statement's examples, the string model, and both parts; the
  statement's part-2 number rides the run instead (its closure is too
  dear for a gate)
- `sample.txt` — the statement's six buttons (4268 in three presses,
  35332647 under the cap)

## Commands

```sh
bend d05/PROOF.bend                      # the day's gate: the thirty-seven laws, seconds
bend d05/run.bend                        # the sample row (4268 / 35332647) - part 2's check
bend d05/run.bend d05/input.txt          # the real input
```
